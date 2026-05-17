class PantryNotification {
  const PantryNotification({
    required this.title,
    required this.message,
    required this.type,
    required this.createdAt,
    this.isRead = false,
  });

  final String title;
  final String message;
  final String type;
  final bool isRead;
  final DateTime createdAt;
}
