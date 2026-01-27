import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { reader, author }

class AuthException implements Exception {
  final String message;
  AuthException(this.message);
}

class AuthenticationService {
  final FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;

  // CRITICAL: Public access to Firestore for advanced operations
  FirebaseFirestore get firestore => _firestore;

  AuthenticationService({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  }) : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance;

  // --- GETTERS (Missing from your snippet) ---

  /// Get current Firebase user
  User? get currentUser => _firebaseAuth.currentUser;

  /// Get current user ID
  String? get currentUserId => _firebaseAuth.currentUser?.uid;

  /// Listen to auth state changes
  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  // --- AUTH ACTIONS ---

  /// Sign up with email, password, and user role
  Future<User> signUpWithEmailAndPassword({
    required String email,
    required String password,
    required String name,
    required UserRole role,
  }) async {
    try {
      // Create Firebase Auth user
      final userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = userCredential.user!;
      final userId = user.uid;

      // Create user document in Firestore
      await _createUserDocument(
        userId: userId,
        name: name,
        email: email.trim(),
        role: role,
      );

      // Update display name
      await user.updateDisplayName(name);

      return user;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_getFirebaseAuthErrorMessage(e));
    } on Exception catch (e) {
      throw AuthException('An unexpected error occurred: ${e.toString()}');
    }
  }

  /// Sign in with email and password
  Future<User> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final userCredential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      // Reload user to ensure we have the latest token/verification status from server
      await userCredential.user?.reload();
      return userCredential.user!;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_getFirebaseAuthErrorMessage(e));
    } on Exception {
      throw AuthException('An unexpected error occurred. Please try again.');
    }
  }

  /// Check if user is verified (with Auto-Sync logic)
  /// FIXED: Removed redundant userId parameter
  Future<bool> isUserVerified() async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) return false;

      // Reload to get the absolute latest status from Firebase
      await user.reload();

      final firebaseVerified = user.emailVerified;

      // Check Firestore status
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (!doc.exists) return false;

      final firestoreVerified = doc.data()?['emailVerified'] ?? false;

      // CRITICAL FIX: If Firebase is verified but Firestore is not, update Firestore
      if (firebaseVerified && !firestoreVerified) {
        await markEmailAsVerified(user.uid);
        return true; // Now they are verified
      }

      return firebaseVerified && firestoreVerified;
    } catch (e) {
      return false;
    }
  }

  /// Update Firestore verification status
  Future<void> markEmailAsVerified(String userId) async {
    try {
      // Update main collection
      await _firestore.collection('users').doc(userId).update({
        'emailVerified': true,
      });

      // Determine role to update sub-collection
      // We read the doc to get role to avoid changing method signature
      final doc = await _firestore.collection('users').doc(userId).get();

      // Added safety check: ensure doc exists and data is present
      if (doc.exists && doc.data() != null) {
        final role = doc.data()?['role'];

        if (role == 'author') {
          await _firestore.collection('authors').doc(userId).update({
            'emailVerified': true,
          });
        } else if (role == 'reader') {
          await _firestore.collection('readers').doc(userId).update({
            'emailVerified': true,
          });
        }
      }
    } catch (e) {
      // Log error but don't throw to avoid blocking login flow
      print('Error updating verification status: $e');
    }
  }

  /// Send email verification (Universal Version)
  Future<void> sendEmailVerification() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw AuthException('No user is currently signed in.');
    }

    // Note: We don't check emailVerified here to allow resending if needed,
    // or handle it in UI.

    try {
      // Use this simple call. It works on old and new versions.
      // Since we can't change URL via code, we rely on Firebase Console for UI.
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw AuthException(_getFirebaseAuthErrorMessage(e));
    } on Exception {
      throw AuthException(
        'Failed to send verification email. Please try again.',
      );
    }
  }

  /// Sign out
  Future<void> signOut() async {
    try {
      await _firebaseAuth.signOut();
    } on Exception {
      throw AuthException('Sign-out failed. Please try again.');
    }
  }

  /// Reload user to get latest verification status
  Future<void> reloadUser() async {
    final user = _firebaseAuth.currentUser;
    if (user != null) {
      await user.reload();
    }
  }

  // --- DATA HELPERS ---

  /// Get user role from Firestore
  Future<UserRole?> getUserRole(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();

      if (!doc.exists) return null;

      final roleString = doc.data()?['role'] as String?;
      if (roleString == null) return null;

      // Convert string to Enum
      return roleString == 'author' ? UserRole.author : UserRole.reader;
    } catch (e) {
      throw AuthException('Failed to get user role: ${e.toString()}');
    }
  }

  /// Get user data from Firestore
  Future<Map<String, dynamic>?> getUserData(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();

      // Return data only if document exists
      return doc.exists ? doc.data() : null;
    } catch (e) {
      throw AuthException('Failed to get user data: ${e.toString()}');
    }
  }

  // --- PRIVATE HELPERS ---

  /// Create user document in Firestore
  Future<void> _createUserDocument({
    required String userId,
    required String name,
    required String email,
    required UserRole role,
  }) async {
    try {
      final userDoc = {
        'id': userId,
        'name': name,
        'email': email,
        'role': role.name, // 'reader' or 'author'
        'profileImage': null,
        'joinedDate': FieldValue.serverTimestamp(),
        'isActive': true,
        'emailVerified': false, // Initially unverified
      };

      // Add role-specific fields
      if (role == UserRole.author) {
        userDoc.addAll({
          'bio': null,
          'articleIds': [],
          'followerCount': 0,
          'followingCount': 0,
          'isVerified': false,
          'totalViews': 0,
          'totalLikes': 0,
          'socialLinks': null,
        });
      } else {
        userDoc.addAll({
          'favouriteArticleIds': [],
          'readArticleIds': [],
          'followingAuthorIds': [],
          'readingHistory': {},
          'bookmarkedArticleIds': [],
          'likedArticleIds': [],
          'readingProgress': {},
          'preferredCategories': [],
        });
      }

      // Store in appropriate collection
      await _firestore.collection('users').doc(userId).set(userDoc);

      // Also store in role-specific collection for easier querying
      if (role == UserRole.author) {
        await _firestore.collection('authors').doc(userId).set(userDoc);
      } else {
        await _firestore.collection('readers').doc(userId).set(userDoc);
      }
    } catch (e) {
      throw AuthException('Failed to create user profile: ${e.toString()}');
    }
  }

  /// Error message helper
  String _getFirebaseAuthErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Invalid email address.';
      case 'user-disabled':
        return 'This user has been disabled.';
      case 'user-not-found':
        return 'No user found with this email.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'email-already-in-use':
        return 'An account with this email already exists.';
      case 'operation-not-allowed':
        return 'Operation not allowed. Please contact support.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'Network error. Please check your connection.';
      case 'requires-recent-login':
        return 'Please log in again to perform this action.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}

// // authentication_service.dart
// import 'package:firebase_auth/firebase_auth.dart';

// class AuthException implements Exception {
//   final String message;
//   AuthException(this.message);
// }

// class AuthenticationService {
//   final FirebaseAuth _firebaseAuth;

//   AuthenticationService({FirebaseAuth? firebaseAuth})
//     : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

//   Future<void> signUpWithEmailAndPassword({
//     required String email,
//     required String password,
//   }) async {
//     try {
//       await _firebaseAuth.createUserWithEmailAndPassword(
//         email: email.trim(),
//         password: password,
//       );
//     } on FirebaseAuthException catch (e) {
//       throw AuthException(_getFirebaseAuthErrorMessage(e));
//     } on Exception {
//       throw AuthException('An unexpected error occurred. Please try again.');
//     }
//   }

//   Future<User> signInWithEmailAndPassword({
//     required String email,
//     required String password,
//   }) async {
//     try {
//       final userCredential = await _firebaseAuth.signInWithEmailAndPassword(
//         email: email.trim(),
//         password: password,
//       );
//       return userCredential.user!;
//     } on FirebaseAuthException catch (e) {
//       throw AuthException(_getFirebaseAuthErrorMessage(e));
//     } on Exception {
//       throw AuthException('An unexpected error occurred. Please try again.');
//     }
//   }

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

//   Future<void> signOut() async {
//     try {
//       await _firebaseAuth.signOut();
//     } on Exception {
//       throw AuthException('Sign-out failed. Please try again.');
//     }
//   }

//   Future<void> reloadUser() async {
//     final user = _firebaseAuth.currentUser;
//     if (user != null) {
//       await user.reload();
//     }
//   }

//   bool get isEmailVerified {
//     final user = _firebaseAuth.currentUser;
//     return user?.emailVerified == true;
//   }

//   User? get currentUser => _firebaseAuth.currentUser;

//   String _getFirebaseAuthErrorMessage(FirebaseAuthException e) {
//     switch (e.code) {
//       case 'invalid-email':
//         return 'Invalid email address.';
//       case 'user-disabled':
//         return 'This user has been disabled.';
//       case 'email-already-in-use':
//         return 'An account with this email already exists.';
//       case 'operation-not-allowed':
//         return 'Operation not allowed. Please contact support.';
//       case 'weak-password':
//         return 'Password must be at least 6 characters.';
//       default:
//         return e.message ?? 'Authentication failed. Please try again.';
//     }
//   }
// }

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
