import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_user.dart';
import 'app_providers.dart';

final authenticatedUserProvider = Provider<AppUser>((ref) {
  return ref.watch(currentUserProvider);
});
