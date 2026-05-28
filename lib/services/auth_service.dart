import 'package:supabase_flutter/supabase_flutter.dart';

class AuthServiceException implements Exception {
  const AuthServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<void> signIn({required String email, required String password}) async {
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      final user = response.user;
      if (user == null) {
        throw const AuthServiceException(
          'Login failed. Please verify your credentials.',
        );
      }

      await _enforceUserOnlyAccess(user);
    } on AuthException catch (error) {
      throw AuthServiceException(error.message);
    }
  }

  Future<void> _enforceUserOnlyAccess(User user) async {
    try {
      final membership = await _supabase
          .from('household_members')
          .select()
          .eq('user_id', user.id)
          .limit(1)
          .maybeSingle();

      final role = membership?['role']?.toString();
      if (role == 'admin') {
        await _supabase.auth.signOut();
        throw const AuthServiceException(
          'Admins must use the web dashboard.',
        );
      }
    } catch (_) {
      // If we cannot verify the membership role, allow the login flow to continue.
    }
  }

  Future<void> register({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {
          if (displayName != null && displayName.trim().isNotEmpty)
            'name': displayName.trim(),
        },
      );

      if (response.user == null) {
        throw const AuthServiceException(
          'Registration failed. Please try again later.',
        );
      }
    } on AuthException catch (error) {
      throw AuthServiceException(error.message);
    }
  }

  Future<void> resetPassword(String email) async {
    try {
      await _supabase.auth.resetPasswordForEmail(email);
    } on AuthException catch (error) {
      throw AuthServiceException(error.message);
    }
  }

  Future<void> signOut() async {
    try {
      await _supabase.auth.signOut();
    } on AuthException catch (error) {
      throw AuthServiceException(error.message);
    }
  }

  Future<void> enforceUserOnlyAccess() async {
    final user = _supabase.auth.currentUser;
    if (user != null) {
      await _enforceUserOnlyAccess(user);
    }
  }

  User? get currentUser => _supabase.auth.currentUser;

  bool get isLoggedIn => currentUser != null;
}
