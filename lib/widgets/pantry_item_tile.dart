import 'package:flutter/material.dart';

import '../models/pantry_item.dart';

class PantryItemTile extends StatelessWidget {
  const PantryItemTile({
    super.key,
    required this.item,
    this.onEdit,
    this.onDelete,
  });

  final PantryItem item;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  Color _statusColor() {
    switch (item.status) {
      case PantryStatus.expired:
        return Colors.red;

      case PantryStatus.expiringSoon:
        return Colors.orange;

      case PantryStatus.lowStock:
        return Colors.amber;

      case PantryStatus.fresh:
        return Colors.green;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 8,
        ),
        leading: _ItemAvatar(
          color: _statusColor(),
        ),
        title: Text(
          item.itemName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          '${item.quantity} ${item.unit} • ${item.status.label}',
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'PHP ${item.price.toStringAsFixed(2)}',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
            PopupMenuButton<_ItemAction>(
              tooltip: 'Item actions',
              onSelected: (value) {
                switch (value) {
                  case _ItemAction.edit:
                    onEdit?.call();

                  case _ItemAction.delete:
                    onDelete?.call();
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: _ItemAction.edit,
                  child: ListTile(
                    leading: Icon(Icons.edit_outlined),
                    title: Text('Edit'),
                  ),
                ),
                PopupMenuItem(
                  value: _ItemAction.delete,
                  child: ListTile(
                    leading: Icon(Icons.delete_outline),
                    title: Text('Delete'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

enum _ItemAction {
  edit,
  delete,
}

class _ItemAvatar extends StatelessWidget {
  const _ItemAvatar({
    required this.color,
  });

  final Color color;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      backgroundColor: color.withValues(alpha: 0.2),
      child: Icon(
        Icons.inventory_2_outlined,
        color: color,
      ),
    );
  }
}
