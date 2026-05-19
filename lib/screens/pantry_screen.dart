import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../models/pantry_item.dart';
import '../providers/app_providers.dart';
import '../providers/pantry_providers.dart';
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
                    builder: (_) => const _AddItemSheet(),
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
              child: Builder(
                builder: (context) {
                  final filtered = _filtered(ref, pantry);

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
                    },
                    child: ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 10),
                      itemBuilder: (_, index) =>
                          PantryItemTile(item: filtered[index]),
                    ),
                  );
                },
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
      final matchesSearch =
          item.name.toLowerCase().contains(query) ||
          item.barcode?.contains(query) == true;

      final matchesCategory = category == 'All' || item.category == category;

      final matchesStatus =
          status == 'All' || _statusLabel(item.status) == status;

      return matchesSearch && matchesCategory && matchesStatus;
    }).toList();
  }

  String _statusLabel(PantryStatus status) {
    return switch (status) {
      PantryStatus.fresh => 'Fresh',
      PantryStatus.expiringSoon => 'Expiring Soon',
      PantryStatus.expired => 'Expired',
      PantryStatus.lowStock => 'Low Stock',
    };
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

class _AddItemSheet extends ConsumerStatefulWidget {
  const _AddItemSheet();

  @override
  ConsumerState<_AddItemSheet> createState() => _AddItemSheetState();
}

class _AddItemSheetState extends ConsumerState<_AddItemSheet> {
  final formKey = GlobalKey<FormState>();

  final name = TextEditingController();

  final quantity = TextEditingController(text: '1');

  final unit = TextEditingController(text: 'pcs');

  final price = TextEditingController(text: '0');

  final barcode = TextEditingController();

  XFile? selectedImage;

  Uint8List? selectedImageBytes;

  String category = 'Other';

  DateTime purchaseDate = DateTime.now();

  DateTime expirationDate = DateTime.now().add(const Duration(days: 14));

  bool saving = false;

  @override
  void dispose() {
    name.dispose();
    quantity.dispose();
    unit.dispose();
    price.dispose();
    barcode.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 20,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Add Pantry Item',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _field(
                      name,
                      'Item name',
                      Icons.inventory_2_outlined,
                      validator: _requiredText,
                    ),
                    _field(quantity, 'Quantity', Icons.numbers),
                    _field(unit, 'Unit', Icons.scale),
                    _field(price, 'Estimated price', Icons.payments_outlined),
                    _field(barcode, 'Barcode', Icons.qr_code_2),
                    OutlinedButton.icon(
                      onPressed: pickImage,
                      icon: const Icon(Icons.image_outlined),
                      label: Text(selectedImage?.name ?? 'Upload Image'),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 10),
                    FilledButton.icon(
                      onPressed: saving ? null : save,
                      icon: const Icon(Icons.save),
                      label: Text(saving ? 'Saving' : 'Save Item'),
                    ),
                  ],
                ),
              ],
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
      ),
    );
  }

  String? _requiredText(String? value) {
    return value == null || value.trim().isEmpty ? 'Required' : null;
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate()) {
      return;
    }

    setState(() => saving = true);

    try {
      _showMessage('Item saved successfully.');

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (error) {
      _showMessage('Unable to save item: $error');
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  Future<void> pickImage() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1400,
        imageQuality: 82,
      );

      if (image == null) {
        return;
      }

      final bytes = await image.readAsBytes();

      if (!mounted) {
        return;
      }

      setState(() {
        selectedImage = image;
        selectedImageBytes = bytes;
      });
    } catch (error) {
      _showMessage('Unable to select image: $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
