import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/pantry_item.dart';
import '../services/mock_data.dart';

final pantryItemsProvider = Provider<List<PantryItem>>((ref) {
  return MockData.pantryItems();
});
