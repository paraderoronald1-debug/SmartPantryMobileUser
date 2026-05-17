import 'package:firebase_auth/firebase_auth.dart';

import '../core/firebase_bootstrap.dart';

class AuthService {
  FirebaseAuth? get _auth =>
      FirebaseBootstrap.configured ? FirebaseAuth.instance : null;

  Stream<User?> authStateChanges() =>
      _auth?.authStateChanges() ?? const Stream.empty();

  Future<void> signIn(String email, String password) async {
    final auth = _auth;
    if (auth == null) return;
    await auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> register(String email, String password) async {
    final auth = _auth;
    if (auth == null) return;
    final credential = await auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await credential.user?.sendEmailVerification();
  }

  Future<void> resetPassword(String email) async {
    final auth = _auth;
    if (auth == null) return;
    await auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> signOut() async => _auth?.signOut();
}
