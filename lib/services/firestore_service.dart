import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/firebase_bootstrap.dart';
import '../models/analytics_summary.dart';
import '../models/notification_model.dart';
import '../models/pantry_item.dart';
import 'mock_data.dart';

class FirestoreService {
  FirestoreService() : _localPantryItems = MockData.pantryItems();

  final List<PantryItem> _localPantryItems;
  final _localPantryChanges = StreamController<List<PantryItem>>.broadcast();

  FirebaseFirestore? get _db =>
      FirebaseBootstrap.configured ? FirebaseFirestore.instance : null;

  Future<void> configureOfflineCache() async {
    if (_db == null) return;
    _db!.settings = const Settings(persistenceEnabled: true);
  }

  Stream<List<PantryItem>> watchPantryItems(String userId) {
    final db = _db;
    if (db == null) return _watchLocalPantryItems(userId);
    return db
        .collection('pantry_items')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(60)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => PantryItem.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  Future<void> upsertPantryItem(PantryItem item) async {
    final db = _db;
    if (db == null) {
      final index = _localPantryItems.indexWhere(
        (stored) => stored.itemId == item.itemId,
      );
      if (index == -1) {
        _localPantryItems.add(item);
      } else {
        _localPantryItems[index] = item;
      }
      _localPantryChanges.add(List.unmodifiable(_localPantryItems));
      return;
    }
    await db
        .collection('pantry_items')
        .doc(item.itemId)
        .set(item.toMap(), SetOptions(merge: true));
  }

  Stream<AnalyticsSummary> watchAnalytics(String userId) {
    final db = _db;
    if (db == null) return Stream.value(MockData.analytics);
    return db.collection('analytics').doc(userId).snapshots().map((doc) {
      final data = doc.data();
      if (data == null) return MockData.analytics;
      return AnalyticsSummary(
        totalSpend: (data['totalSpend'] as num?)?.toDouble() ?? 0,
        wasteScore: (data['wasteScore'] as num?)?.toInt() ?? 0,
        budgetSaved: (data['budgetSaved'] as num?)?.toDouble() ?? 0,
        monthlyPrediction: (data['monthlyPrediction'] as num?)?.toDouble() ?? 0,
      );
    });
  }

  Stream<List<PantryNotification>> watchNotifications(String userId) {
    final db = _db;
    if (db == null) return Stream.value(MockData.notifications());
    return db
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(20)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) {
            final data = doc.data();
            return PantryNotification(
              title: data['title']?.toString() ?? 'Notification',
              message: data['message']?.toString() ?? '',
              type: data['type']?.toString() ?? 'general',
              isRead: data['isRead'] == true,
              createdAt: _readDate(data['createdAt']),
            );
          }).toList(),
        );
  }

  Stream<List<PantryItem>> _watchLocalPantryItems(String userId) async* {
    yield _localItemsFor(userId);
    yield* _localPantryChanges.stream.map((_) => _localItemsFor(userId));
  }

  List<PantryItem> _localItemsFor(String userId) {
    final items = _localPantryItems
        .where((item) => item.userId == userId)
        .toList();
    items.sort((left, right) => right.createdAt.compareTo(left.createdAt));
    return List.unmodifiable(items);
  }

  DateTime _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.tryParse(value?.toString() ?? '') ?? DateTime.now();
  }

  void dispose() {
    _localPantryChanges.close();
  }
}
