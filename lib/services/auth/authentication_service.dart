// authentication_service.dart
import 'package:firebase_auth/firebase_auth.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);
}

class AuthenticationService {
  final FirebaseAuth _firebaseAuth;

  AuthenticationService({FirebaseAuth? firebaseAuth})
    : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  Future<void> signUpWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException(_getFirebaseAuthErrorMessage(e));
    } on Exception {
      throw AuthException('An unexpected error occurred. Please try again.');
    }
  }

  Future<User> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final userCredential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return userCredential.user!;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_getFirebaseAuthErrorMessage(e));
    } on Exception {
      throw AuthException('An unexpected error occurred. Please try again.');
    }
  }

  Future<void> sendEmailVerification() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw AuthException('No user is currently signed in.');
    }
    if (user.emailVerified) {
      throw AuthException('Email is already verified.');
    }
    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw AuthException(_getFirebaseAuthErrorMessage(e));
    } on Exception {
      throw AuthException(
        'Failed to send verification email. Please try again.',
      );
    }
  }

  Future<void> signOut() async {
    try {
      await _firebaseAuth.signOut();
    } on Exception {
      throw AuthException('Sign-out failed. Please try again.');
    }
  }

  Future<void> reloadUser() async {
    final user = _firebaseAuth.currentUser;
    if (user != null) {
      await user.reload();
    }
  }

  bool get isEmailVerified {
    final user = _firebaseAuth.currentUser;
    return user?.emailVerified == true;
  }

  User? get currentUser => _firebaseAuth.currentUser;

  String _getFirebaseAuthErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Invalid email address.';
      case 'user-disabled':
        return 'This user has been disabled.';
      case 'email-already-in-use':
        return 'An account with this email already exists.';
      case 'operation-not-allowed':
        return 'Operation not allowed. Please contact support.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}

// import 'package:firebase_auth/firebase_auth.dart';

// class AuthException implements Exception {
//   final String message;
//   AuthException(this.message);
// }

// class AuthenticationService {
//   final FirebaseAuth _firebaseAuth;

//   AuthenticationService({FirebaseAuth? firebaseAuth})
//     : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

//   // ... (your existing signUp/signIn methods) ...
//   Future<User?> signUpWithEmailAndPassword(
//     String email,
//     String password,
//   ) async {
//     if (email.trim().isEmpty || password.trim().isEmpty) {
//       throw AuthException("Email and password can not be empty");
//     }
//     try {
//       UserCredential userCredential = await _firebaseAuth
//           .createUserWithEmailAndPassword(email: email, password: password);
//       return userCredential.user;
//     } on FirebaseAuthException catch (e) {
//       // ✅ Map Firebase errors to user-friendly messages
//       final message = _getFirebaseAuthErrorMessage(e);
//       throw AuthException(message);
//     } on Exception {
//       throw AuthException("An unexpected error occured. Please try again!");
//     }
//   }

//   Future<User?> signInWithEmailAndPassword(
//     String email,
//     String password,
//   ) async {
//     if (email.trim().isEmpty || password.trim().isEmpty) {
//       throw AuthException("Email and password can not be empty");
//     }
//     try {
//       UserCredential userCredential = await _firebaseAuth
//           .signInWithEmailAndPassword(email: email, password: password);
//       return userCredential.user;
//     } on FirebaseAuthException catch (e) {
//       final message = _getFirebaseAuthErrorMessage(e);
//       throw AuthException(message);
//     } on Exception {
//       throw AuthException("An unexpected error occured. Please try again");
//     }
//   }

//   // 👇 NEW: Send email verification
//   Future<void> sendEmailVerification() async {
//     final user = _firebaseAuth.currentUser;
//     if (user == null) {
//       throw AuthException('No user is currently signed in.');
//     }
//     if (user.emailVerified) {
//       throw AuthException('Email is already verified.');
//     }
//     try {
//       await user.sendEmailVerification();
//     } on FirebaseAuthException catch (e) {
//       throw AuthException(_getFirebaseAuthErrorMessage(e));
//     } on Exception {
//       throw AuthException(
//         'Failed to send verification email. Please try again.',
//       );
//     }
//   }

//   // 👇 NEW: Sign out current user
//   Future<void> signOut() async {
//     try {
//       await _firebaseAuth.signOut();
//     } on FirebaseAuthException catch (e) {
//       throw AuthException('Sign-out failed: ${e.message}');
//     } on Exception {
//       throw AuthException('An unexpected error occurred during sign-out.');
//     }
//   }

//   // 👇 NEW: Check if current user's email is verified
//   bool get isEmailVerified {
//     final user = _firebaseAuth.currentUser;
//     return user?.emailVerified == true;
//   }

//   // 👇 NEW: Get current user (safe)
//   User? get currentUser => _firebaseAuth.currentUser;

//   // ... (keep your existing _getFirebaseAuthErrorMessage method) ...
//   // Helper to translate Firebase error codes
//   String _getFirebaseAuthErrorMessage(FirebaseAuthException e) {
//     switch (e.code) {
//       case "invalid-email":
//         return "Invalid email address.";
//       case "user-disabled":
//         return "This user has been disabled.";
//       case "user-not-found":
//         return "No user found with this email";
//       case "wrong-password":
//         return "Incorrect password";
//       case "email-already-in-use":
//         return "An account with this email already exists";
//       case "operation-not-allowed":
//         return "Operation not allowed, PLease contact support";
//       case "too-many-requests":
//         return "Too many requests. Try again later";
//       default:
//         return e.message ?? "Authentcation failed. Please try again!";
//     }
//   }
// }
