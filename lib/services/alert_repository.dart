import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/notification_model.dart';
import 'supabase_select_utils.dart';

class AlertRepository {
  AlertRepository(this._client);

  final SupabaseClient _client;

  static const _table = 'alerts';

  Stream<List<PantryNotification>> watchAlerts(String householdId) {
    if (householdId.isEmpty) {
      return Stream.value(const <PantryNotification>[]);
    }

    return _client
        .from(_table)
        .stream(primaryKey: ['id'])
        .eq('household_id', householdId)
        .order('created_at', ascending: false)
        .map((rows) {
          return (rows as List)
              .whereType<Map<String, dynamic>>()
              .map(PantryNotification.fromMap)
              .toList(growable: false);
        });
  }

  Future<List<PantryNotification>> fetchAlerts(String householdId) async {
    if (householdId.isEmpty) {
      return const <PantryNotification>[];
    }

    final rows = await _client
        .from(_table)
        .select()
        .eq('household_id', householdId)
        .order('created_at', ascending: false)
        .limit(50);

    return (rows as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(PantryNotification.fromMap)
        .toList(growable: false);
  }

  Future<void> createAlert({
    required String householdId,
    required String title,
    required String message,
    required String type,
    String? userId,
  }) async {
    final normalizedTitle = title.trim();
    if (normalizedTitle.isEmpty || message.trim().isEmpty) {
      return;
    }

    final existing = await _client
        .from(_table)
        .select(normalizeSelect('id'))
        .eq('household_id', householdId)
        .eq('title', normalizedTitle)
        .eq('alert_type', type)
        .gte(
            'created_at',
            DateTime.now()
                .subtract(const Duration(hours: 12))
                .toIso8601String());

    if ((existing as List).isNotEmpty) {
      return;
    }

    await _client.from(_table).insert({
      'household_id': householdId,
      'title': normalizedTitle,
      'message': message.trim(),
      'alert_type': type,
      'user_id': userId,
      'is_read': false,
    });
  }
}
