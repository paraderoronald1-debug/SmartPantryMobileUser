import 'package:flutter/material.dart';

import '../models/pantry_item.dart';

class PantryItemTile extends StatelessWidget {
  const PantryItemTile({super.key, required this.item});

  final PantryItem item;

  Color _statusColor() {
    switch (item.status) {
      case PantryStatus.expired:
        return Colors.red;

      case PantryStatus.expiringSoon:
        return Colors.orange;

      case PantryStatus.lowStock:
        return Colors.amber;

      default:
        return Colors.green;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _statusColor().withValues(alpha: 0.2),
          child: Icon(Icons.inventory_2_outlined, color: _statusColor()),
        ),
        title: Text(item.name),
        subtitle: Text('${item.quantity} ${item.unit}'),
        trailing: Text('₱${item.price.toStringAsFixed(2)}'),
      ),
    );
  }
}
