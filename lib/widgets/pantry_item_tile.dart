import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/pantry_item.dart';

class PantryItemTile extends StatelessWidget {
  const PantryItemTile({super.key, required this.item});

  final PantryItem item;

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(item.status);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withValues(alpha: .05)),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(14),
            ),
            clipBehavior: Clip.antiAlias,
            child: _thumbnail(statusColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_quantityText(item.quantity)} ${item.unit} - ${item.category} - Added ${DateFormat.MMMd().format(item.createdAt)}',
                ),
              ],
            ),
          ),
          Chip(
            label: Text(_statusLabel(item.status)),
            side: BorderSide.none,
            backgroundColor: statusColor.withValues(alpha: .12),
            labelStyle: TextStyle(
              color: statusColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Color _statusColor(PantryStatus status) {
    return switch (status) {
      PantryStatus.fresh => const Color(0xFF16A34A),
      PantryStatus.expiringSoon => const Color(0xFFF59E0B),
      PantryStatus.expired => const Color(0xFFEF4444),
      PantryStatus.lowStock => const Color(0xFF2563EB),
    };
  }

  String _statusLabel(PantryStatus status) {
    return switch (status) {
      PantryStatus.fresh => 'Fresh',
      PantryStatus.expiringSoon => 'Expiring Soon',
      PantryStatus.expired => 'Expired',
      PantryStatus.lowStock => 'Low Stock',
    };
  }

  IconData _iconForCategory(String category) {
    return switch (category) {
      'Dairy' => Icons.local_drink,
      'Fruit' => Icons.eco,
      'Vegetables' => Icons.grass,
      'Protein' => Icons.egg_alt,
      'Grains' => Icons.rice_bowl,
      _ => Icons.inventory_2,
    };
  }

  String _quantityText(double value) {
    return value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(1);
  }

  Widget _thumbnail(Color statusColor) {
    final imageUrl = item.imageUrl;
    if (imageUrl == null) {
      return Icon(_iconForCategory(item.category), color: statusColor);
    }

    final uri = Uri.tryParse(imageUrl);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      return Icon(_iconForCategory(item.category), color: statusColor);
    }

    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return Icon(_iconForCategory(item.category), color: statusColor);
      },
    );
  }
}
