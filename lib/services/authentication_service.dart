import 'package:firebase_auth/firebase_auth.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);
}

class AuthenticationService {
  final FirebaseAuth _firebaseAuth;

  // ✅ Inject FirebaseAuth (enables testing & flexibility)
  AuthenticationService({FirebaseAuth? firebaseAuth})
    : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  Future<User?> signUpWithEmailAndPassword(
    String email,
    String password,
  ) async {
    if (email.trim().isEmpty || password.trim().isEmpty) {
      throw AuthException("Email and password can not be empty");
    }
    try {
      UserCredential userCredential = await _firebaseAuth
          .createUserWithEmailAndPassword(email: email, password: password);
      return userCredential.user;
    } on FirebaseAuthException catch (e) {
      // ✅ Map Firebase errors to user-friendly messages
      final message = _getFirebaseAuthErrorMessage(e);
      throw AuthException(message);
    } on Exception {
      throw AuthException("An unexpected error occured. Please try again!");
    }
  }

  Future<User?> signInWithEmailAndPassword(
    String email,
    String password,
  ) async {
    try {
      UserCredential userCredential = await _firebaseAuth
          .signInWithEmailAndPassword(email: email, password: password);
      return userCredential.user;
    } on FirebaseAuthException catch (e) {
      print(e.message);
      return null;
    }
  }
}
