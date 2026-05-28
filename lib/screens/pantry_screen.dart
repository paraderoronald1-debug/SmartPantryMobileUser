import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/pantry_item.dart';
import '../providers/app_providers.dart';
import '../providers/pantry_providers.dart';
import '../screens/barcode_scanner_screen.dart';
import '../services/barcode_service.dart';
import '../services/error_handler.dart';
import '../widgets/empty_state.dart';
import '../widgets/pantry_item_tile.dart';

class PantryScreen extends ConsumerWidget {
  const PantryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pantry = ref.watch(pantryItemsProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Pantry Management',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    builder: (_) => const _ItemFormSheet(),
                  ),
                  icon: const Icon(Icons.add),
                  label: const Text('Add Item'),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: 320,
                  child: TextField(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search pantry',
                    ),
                    onChanged: (value) {
                      ref.read(searchProvider.notifier).set(value);
                    },
                  ),
                ),
                _FilterDropDown(
                  provider: categoryFilterProvider,
                  values: const [
                    'All',
                    'Dairy',
                    'Fruit',
                    'Vegetables',
                    'Protein',
                    'Grains',
                    'Other',
                  ],
                ),
                _FilterDropDown(
                  provider: statusFilterProvider,
                  values: const [
                    'All',
                    'Fresh',
                    'Expiring Soon',
                    'Expired',
                    'Low Stock',
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),
            Expanded(
              child: pantry.when(
                data: (items) {
                  final filtered = _filtered(ref, items);

                  if (filtered.isEmpty) {
                    return const EmptyState(
                      title: 'No pantry items found',
                      message: 'Try another filter or add your first item.',
                      icon: Icons.inventory_2_outlined,
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(pantryItemsProvider);
                      await ref.read(pantryItemsProvider.future);
                    },
                    child: ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        return PantryItemTile(
                          item: item,
                          onEdit: () => showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            useSafeArea: true,
                            builder: (_) => _ItemFormSheet(initialItem: item),
                          ),
                          onDelete: () => _confirmDelete(context, ref, item),
                        );
                      },
                    ),
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => EmptyState(
                  title: 'Unable to load pantry',
                  message: ErrorHandler.messageFor(error),
                  icon: Icons.error_outline,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<PantryItem> _filtered(WidgetRef ref, List<PantryItem> items) {
    final query = ref.watch(searchProvider).toLowerCase();
    final category = ref.watch(categoryFilterProvider);
    final status = ref.watch(statusFilterProvider);

    return items.where((item) {
      final matchesSearch = item.name.toLowerCase().contains(query);
      final matchesCategory = category == 'All' || item.category == category;
      final matchesStatus = status == 'All' || item.status.label == status;

      return matchesSearch && matchesCategory && matchesStatus;
    }).toList();
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    PantryItem item,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete item'),
        content: Text('Delete ${item.name} from your pantry?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    try {
      await ref.read(pantryRepositoryProvider).deleteItem(item);
      ref.invalidate(pantryItemsProvider);

      if (context.mounted) {
        ErrorHandler.showMessage(context, 'Item deleted.');
      }
    } catch (error) {
      if (context.mounted) {
        ErrorHandler.showError(context, error);
      }
    }
  }
}

class _FilterDropDown extends ConsumerWidget {
  const _FilterDropDown({required this.provider, required this.values});

  final NotifierProvider<ValueController<String>, String> provider;
  final List<String> values;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      width: 190,
      child: DropdownButtonFormField<String>(
        initialValue: ref.watch(provider),
        decoration: const InputDecoration(),
        items: values
            .map((value) => DropdownMenuItem(value: value, child: Text(value)))
            .toList(),
        onChanged: (value) {
          if (value != null) {
            ref.read(provider.notifier).set(value);
          }
        },
      ),
    );
  }
}

class _ItemFormSheet extends ConsumerStatefulWidget {
  const _ItemFormSheet({this.initialItem});

  final PantryItem? initialItem;

  @override
  ConsumerState<_ItemFormSheet> createState() => _ItemFormSheetState();
}

class _ItemFormSheetState extends ConsumerState<_ItemFormSheet> {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final quantityController = TextEditingController(text: '1');
  final unitController = TextEditingController(text: 'pcs');
  final priceController = TextEditingController(text: '0');
  String category = 'Other';
  DateTime expirationDate = DateTime.now().add(const Duration(days: 14));
  bool saving = false;

  bool get editing => widget.initialItem != null;

  final BarcodeService _barcodeService = BarcodeService();

  static const _knownCategories = [
    'Dairy',
    'Fruit',
    'Vegetables',
    'Protein',
    'Grains',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    final item = widget.initialItem;
    if (item == null) {
      return;
    }

    nameController.text = item.name;
    quantityController.text = _formatNumber(item.quantity);
    unitController.text = item.unit;
    priceController.text = _formatNumber(item.price);
    category = item.category;
    expirationDate = item.expirationDate;
  }

  @override
  void dispose() {
    nameController.dispose();
    quantityController.dispose();
    unitController.dispose();
    priceController.dispose();
    super.dispose();
  }

  String _normalizeCategory(String rawCategory) {
    final normalized = rawCategory.toLowerCase();
    for (final value in _knownCategories) {
      if (normalized.contains(value.toLowerCase())) {
        return value;
      }
    }
    return 'Other';
  }

  Future<void> scanBarcode() async {
    try {
      final barcode = await Navigator.of(context).push<String?>(
        MaterialPageRoute(
          builder: (context) => const BarcodeScannerScreen(),
        ),
      );

      if (barcode == null || barcode.trim().isEmpty) {
        return;
      }

      final product = await _barcodeService.fetchProduct(barcode.trim());

      if (!mounted) {
        return;
      }

      setState(() {
        if (product?.name.isNotEmpty == true) {
          nameController.text = product!.name;
        }
        if (product?.category.isNotEmpty == true) {
          category = _normalizeCategory(product!.category);
        }
      });

      if (product == null && context.mounted) {
        ErrorHandler.showMessage(
          context,
          'Barcode scanned successfully. No product details were available.',
        );
      }
    } catch (error) {
      if (mounted) {
        ErrorHandler.showError(context, error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 20,
        bottom: bottomInset + 24,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    editing ? 'Edit Pantry Item' : 'Add Pantry Item',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _field(
                        nameController,
                        'Item name',
                        Icons.inventory_2_outlined,
                        validator: _requiredText,
                      ),
                      _numberField(
                        quantityController,
                        'Quantity',
                        Icons.numbers,
                      ),
                      _field(
                        unitController,
                        'Unit',
                        Icons.scale,
                        validator: _requiredText,
                      ),
                      _numberField(
                        priceController,
                        'Price',
                        Icons.payments_outlined,
                      ),
                      SizedBox(
                        width: 220,
                        child: FilledButton.icon(
                          onPressed: saving ? null : scanBarcode,
                          icon: const Icon(Icons.qr_code_scanner),
                          label: const Text('Scan Barcode'),
                        ),
                      ),
                      SizedBox(
                        width: 220,
                        child: DropdownButtonFormField<String>(
                          initialValue: category,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                            prefixIcon: Icon(Icons.category_outlined),
                          ),
                          items: const [
                            'Dairy',
                            'Fruit',
                            'Vegetables',
                            'Protein',
                            'Grains',
                            'Other',
                          ]
                              .map(
                                (value) => DropdownMenuItem(
                                  value: value,
                                  child: Text(value),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => category = value);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _DateButton(
                        label: 'Expires',
                        date: expirationDate,
                        onTap: () => _pickDate(
                          current: expirationDate,
                          onChanged: (value) =>
                              setState(() => expirationDate = value),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: saving ? null : () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.icon(
                        onPressed: saving ? null : save,
                        icon: saving
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.save),
                        label: Text(saving ? 'Saving' : 'Save Item'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  SizedBox _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    FormFieldValidator<String>? validator,
  }) {
    return SizedBox(
      width: 220,
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
        validator: validator,
        textInputAction: TextInputAction.next,
      ),
    );
  }

  SizedBox _numberField(
    TextEditingController controller,
    String label,
    IconData icon,
  ) {
    return SizedBox(
      width: 220,
      child: TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
        ],
        decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
        validator: (value) {
          final parsed = _readNumber(value);
          if (parsed == null || parsed < 0) {
            return 'Enter a valid number.';
          }
          return null;
        },
        textInputAction: TextInputAction.next,
      ),
    );
  }

  String? _requiredText(String? value) {
    return value == null || value.trim().isEmpty ? 'Required' : null;
  }

  Future<void> _pickDate({
    required DateTime current,
    required ValueChanged<DateTime> onChanged,
  }) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (selected != null && mounted) {
      onChanged(selected);
    }
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate()) {
      return;
    }

    final user = ref.read(currentUserProvider);
    final household = ref
        .read(currentHouseholdProvider)
        .maybeWhen(data: (value) => value, orElse: () => null);

    if (user.uid.isEmpty) {
      ErrorHandler.showError(context, 'Please sign in before saving items.');
      return;
    }

    if (household == null) {
      ErrorHandler.showError(
        context,
        'Create or join a household before saving pantry items.',
      );
      return;
    }

    setState(() => saving = true);

    try {
      final repository = ref.read(pantryRepositoryProvider);
      final quantity = _readNumber(quantityController.text) ?? 0;
      final price = _readNumber(priceController.text) ?? 0;

      if (editing) {
        final item = widget.initialItem!.copyWith(
          householdId: household.id,
          addedBy: user.uid,
          itemName: nameController.text.trim(),
          category: category,
          quantity: quantity,
          unit: unitController.text.trim(),
          expirationDate: expirationDate,
          price: price,
          status: PantryItem.evaluateStatus(
            quantity: quantity,
            expirationDate: expirationDate,
          ),
        );

        await repository.updateItem(item);
      } else {
        await repository.createItem(
          householdId: household.id,
          addedBy: user.uid,
          name: nameController.text.trim(),
          category: category,
          quantity: quantity,
          unit: unitController.text.trim(),
          expirationDate: expirationDate,
          price: price,
        );
      }

      ref.invalidate(pantryItemsProvider);

      if (!mounted) {
        return;
      }

      ErrorHandler.showMessage(
        context,
        editing ? 'Item updated successfully.' : 'Item saved successfully.',
      );
      Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        ErrorHandler.showError(context, error);
      }
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  double? _readNumber(String? value) {
    if (value == null) {
      return null;
    }

    return double.tryParse(value.replaceAll(',', '').trim());
  }

  String _formatNumber(double value) {
    return value % 1 == 0 ? value.toStringAsFixed(0) : value.toString();
  }
}

class _DateButton extends StatelessWidget {
  const _DateButton({
    required this.label,
    required this.date,
    required this.onTap,
  });

  final String label;
  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.calendar_month),
      label: Text('$label ${date.month}/${date.day}/${date.year}'),
    );
  }
}
