import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class FirebaseBootstrap {
  static bool configured = false;

  static Future<void> initialize() async {
    try {
      await Firebase.initializeApp();
      configured = true;
    } catch (error) {
      configured = false;
      debugPrint(
        'Firebase is not configured yet. Using local demo data. $error',
      );
    }
  }
}
