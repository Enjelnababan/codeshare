import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Register
  Future<UserCredential> register({
    required String email,
    required String password,
  }) async {
    UserCredential userCredential =
        await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    return userCredential;
  }

  // Login
  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    UserCredential userCredential =
        await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    return userCredential;
  }

  // Logout
  Future<void> logout() async {
    await _auth.signOut();
  }

  // Kirim Email Verification
  Future<void> sendEmailVerification() async {
    User? user = _auth.currentUser;

    if (user != null && !user.emailVerified) {
      await user.sendEmailVerification();
    }
  }

  // User yang sedang login
  User? getCurrentUser() {
    return _auth.currentUser;
  }

  // Reload user
  Future<void> reloadUser() async {
    await _auth.currentUser?.reload();
  }
}