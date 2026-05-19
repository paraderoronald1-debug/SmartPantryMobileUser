import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import 'token_storage_service.dart';

/// Service for managing user session persistence and auto-login.
class SessionManager {
  final TokenStorageService _tokenStorage;

  SessionManager(this._tokenStorage);

  /// Initialize session manager
  Future<void> init() async {
    // Initialization if needed
  }

  /// Restore session from persistent storage
  Future<AppUser?> restoreSession() async {
    try {
      final authData = await _tokenStorage.getAuthData();
      final userId = authData['userId'];
      final userEmail = authData['userEmail'];
      final accessToken = authData['accessToken'];

      if (userId == null || userEmail == null || accessToken == null) {
        return null;
      }

      // Create a minimal AppUser object from stored data
      // Full user data will be fetched from API when needed
      return AppUser(
        uid: userId,
        name: userEmail.split('@')[0],
        email: userEmail,
        role: 'household_admin',
      );
    } catch (e) {
      debugPrint('Error restoring session: $e');
      return null;
    }
  }

  /// Save session after login
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required AppUser user,
  }) async {
    await _tokenStorage.saveAuthData(
      accessToken: accessToken,
      refreshToken: refreshToken,
      userId: user.uid,
      userEmail: user.email,
    );
  }

  /// Clear session on logout
  Future<void> clearSession() async {
    await _tokenStorage.clearAuthData();
  }

  /// Check if session is valid
  Future<bool> isSessionValid() async {
    final hasToken = await _tokenStorage.hasAuthToken();
    if (!hasToken) return false;

    // Could add token expiry check here in the future
    return true;
  }

  /// Get current access token
  Future<String?> getAccessToken() async {
    return await _tokenStorage.getAccessToken();
  }

  /// Update access token (after refresh)
  Future<void> updateAccessToken(String newToken) async {
    await _tokenStorage.saveAccessToken(newToken);
  }
}
