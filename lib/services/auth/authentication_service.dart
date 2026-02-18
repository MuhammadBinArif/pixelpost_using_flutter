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

  FirebaseFirestore get firestore => _firestore;

  AuthenticationService({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  }) : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance;

  // --- GETTERS ---
  User? get currentUser => _firebaseAuth.currentUser;
  String? get currentUserId => _firebaseAuth.currentUser?.uid;
  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  // --- AUTH ACTIONS ---
  Future<User> signUpWithEmailAndPassword({
    required String email,
    required String password,
    required String name,
    required UserRole role,
  }) async {
    try {
      final userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = userCredential.user!;
      final userId = user.uid;

      await _createUserDocument(
        userId: userId,
        name: name,
        email: email.trim(),
        role: role,
      );

      await user.updateDisplayName(name);
      return user;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_getFirebaseAuthErrorMessage(e));
    } catch (e) {
      throw AuthException('An unexpected error occurred: ${e.toString()}');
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
      await userCredential.user?.reload();
      return userCredential.user!;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_getFirebaseAuthErrorMessage(e));
    } catch (e) {
      throw AuthException('An unexpected error occurred. Please try again.');
    }
  }

  Future<bool> isUserVerified() async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) return false;

      await user.reload();
      final firebaseVerified = user.emailVerified;

      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (!doc.exists || doc.data() == null) return false;

      final firestoreVerified = doc.data()!['emailVerified'] ?? false;

      // Sync if needed
      if (firebaseVerified && !firestoreVerified) {
        await _updateVerificationStatus(user.uid, true);
        return true;
      }

      return firebaseVerified && firestoreVerified;
    } catch (e) {
      print('Error checking verification: $e');
      return false;
    }
  }

  Future<void> _updateVerificationStatus(String userId, bool verified) async {
    try {
      final batch = _firestore.batch();

      // Update main users collection
      batch.update(_firestore.collection('users').doc(userId), {
        'emailVerified': verified,
      });

      // Update role-specific collection
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (userDoc.exists && userDoc.data() != null) {
        final role = userDoc.data()!['role'];
        if (role == 'author') {
          batch.update(_firestore.collection('authors').doc(userId), {
            'emailVerified': verified,
          });
        } else if (role == 'reader') {
          batch.update(_firestore.collection('readers').doc(userId), {
            'emailVerified': verified,
          });
        }
      }

      await batch.commit();
    } catch (e) {
      print('Error updating verification status: $e');
    }
  }

  Future<void> sendEmailVerification() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw AuthException('No user is currently signed in.');
    }

    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw AuthException(_getFirebaseAuthErrorMessage(e));
    } catch (e) {
      throw AuthException('Failed to send verification email.');
    }
  }

  Future<void> signOut() async {
    try {
      await _firebaseAuth.signOut();
    } catch (e) {
      throw AuthException('Sign-out failed.');
    }
  }

  Future<void> reloadUser() async {
    final user = _firebaseAuth.currentUser;
    if (user != null) {
      await user.reload();
    }
  }

  // --- DATA HELPERS ---
  Future<UserRole?> getUserRole(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (!doc.exists || doc.data() == null) return null;

      final roleString = doc.data()!['role'] as String?;
      return roleString == 'author' ? UserRole.author : UserRole.reader;
    } catch (e) {
      throw AuthException('Failed to get user role: ${e.toString()}');
    }
  }

  Future<Map<String, dynamic>?> getUserData(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      return doc.exists && doc.data() != null ? doc.data() : null;
    } catch (e) {
      throw AuthException('Failed to get user data: ${e.toString()}');
    }
  }

  // --- PRIVATE HELPERS ---
  Future<void> _createUserDocument({
    required String userId,
    required String name,
    required String email,
    required UserRole role,
  }) async {
    try {
      final timestamp = FieldValue.serverTimestamp();
      final baseUserData = {
        'id': userId,
        'name': name,
        'email': email,
        'role': role.name,
        'profileImage': null,
        'joinedDate': timestamp,
        'isActive': true,
        'emailVerified': false,
      };

      final userSpecificData = role == UserRole.author
          ? {
              'bio': null,
              'articleIds': [],
              'followerCount': 0,
              'followingCount': 0,
              'isVerified': false,
              'totalViews': 0,
              'totalLikes': 0,
              'socialLinks': null,
            }
          : {
              'favouriteArticleIds': [],
              'readArticleIds': [],
              'followingAuthorIds': [],
              'readingHistory': {},
              'bookmarkedArticleIds': [],
              'likedArticleIds': [],
              'readingProgress': {},
              'preferredCategories': [],
            };

      final completeUserData = {...baseUserData, ...userSpecificData};

      final batch = _firestore.batch();
      batch.set(_firestore.collection('users').doc(userId), completeUserData);

      if (role == UserRole.author) {
        batch.set(
          _firestore.collection('authors').doc(userId),
          completeUserData,
        );
      } else {
        batch.set(
          _firestore.collection('readers').doc(userId),
          completeUserData,
        );
      }

      await batch.commit();
    } catch (e) {
      throw AuthException('Failed to create user profile: ${e.toString()}');
    }
  }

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
        return 'Operation not allowed.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'Network error. Please check your connection.';
      case 'requires-recent-login':
        return 'Please log in again to perform this action.';
      default:
        return e.message ?? 'Authentication failed.';
    }
  }
}
