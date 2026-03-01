import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:pixelpost_using_flutter/models/author.dart';
import 'package:pixelpost_using_flutter/models/reader.dart';
import 'package:pixelpost_using_flutter/models/user.dart' as UserModels;
import 'package:pixelpost_using_flutter/services/auth/authentication_service.dart'
    as AuthService;

class AuthProvider extends ChangeNotifier {
  // ==================== STATE ====================
  UserModels.User? _currentUser;
  UserModels.UserRole? _userRole;
  bool _isLoading = false;
  String? _errorMessage;

  // ✅ Store subscription to cancel later (prevents memory leaks)
  StreamSubscription? _authSubscription;

  final AuthService.AuthenticationService _authService;

  AuthProvider(this._authService);

  // ==================== GETTERS ====================
  UserModels.User? get currentUser => _currentUser;
  UserModels.UserRole? get userRole => _userRole;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // ✅ Simple boolean checks for UI
  bool get isAuthenticated => _currentUser != null;
  bool get isAuthor => _userRole == UserModels.UserRole.author;
  bool get isReader => _userRole == UserModels.UserRole.reader;

  // ==================== INITIALIZATION ====================

  /// Initialize auth provider - call this from main.dart
  Future<void> initialize() async {
    listenToAuthState();
    await checkAuthStatus();
  }

  /// Listen to Firebase auth state changes
  void listenToAuthState() {
    // ✅ Store subscription so we can cancel it in dispose()
    _authSubscription = _authService.authStateChanges.listen((user) async {
      if (user == null) {
        _clearUser();
        return;
      }

      try {
        await _loadUserData(user.uid);
      } catch (e) {
        _handleError(e);
      }
    }, onError: (error) => _handleError(error));
  }

  /// Load user data from Firestore
  Future<void> _loadUserData(String uid) async {
    try {
      final isVerified = await _authService.isUserVerified();
      if (!isVerified) {
        _clearUser();
        return;
      }

      final role = await _authService.getUserRole(uid);
      final userData = await _authService.getUserData(uid);

      if (userData == null || role == null) {
        _clearUser();
        return;
      }

      // ✅ Create appropriate user model based on role
      _currentUser = role == AuthService.UserRole.author
          ? Author.fromMap(userData, documentId: uid)
          : Reader.fromMap(userData, documentId: uid);

      _userRole = _convertUserRole(role);
      notifyListeners();
    } catch (e) {
      rethrow; // Let caller handle error
    }
  }

  /// Check auth status on app start
  Future<void> checkAuthStatus() async {
    _setLoading(true);
    try {
      final currentUser = _authService.currentUser;
      if (currentUser != null) {
        await _loadUserData(currentUser.uid);
      } else {
        _clearUser();
      }
    } catch (e) {
      _handleError(e);
      _clearUser();
    } finally {
      _setLoading(false);
    }
  }

  // ==================== AUTH ACTIONS ====================

  /// Login with email/password
  Future<bool> login(String email, String password) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      final user = await _authService.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final isVerified = await _authService.isUserVerified();
      if (!isVerified) {
        throw AuthService.AuthException(
          'Please verify your email before logging in.',
        );
      }

      await _loadUserData(user.uid);
      _setLoading(false);
      return true;
    } catch (e) {
      _handleError(e);
      _setLoading(false);
      return false;
    }
  }

  /// Register new user
  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required UserModels.UserRole role,
  }) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      final serviceRole = _convertToServiceRole(role);
      if (serviceRole == null) {
        throw AuthService.AuthException("Invalid user role");
      }

      await _authService.signUpWithEmailAndPassword(
        email: email,
        password: password,
        name: name,
        role: serviceRole,
      );

      await _authService.sendEmailVerification();
      _setLoading(false);
      return true;
    } on AuthService.AuthException catch (e) {
      _handleError(e);
      _setLoading(false);
      return false;
    } catch (e) {
      _handleError(e);
      _setLoading(false);
      return false;
    }
  }

  /// Logout user
  Future<void> logout() async {
    try {
      await _authService.signOut();
      _clearUser();
    } catch (e) {
      _handleError(AuthService.AuthException('Sign-out failed'));
    }
  }

  /// Update user profile (name or profile image)
  Future<void> updateProfile({String? name, String? profileImage}) async {
    if (_currentUser == null) return;

    _setLoading(true);
    try {
      // Update Firebase Auth display name if changing name
      if (name != null) {
        await _authService.currentUser?.updateDisplayName(name);
      }

      // Prepare Firestore updates
      final updates = <String, dynamic>{};
      if (name != null) updates['name'] = name;
      if (profileImage != null) updates['profileImage'] = profileImage;

      if (updates.isNotEmpty) {
        final batch = _authService.firestore.batch();
        final uid = _currentUser!.id;

        // Update users collection
        batch.update(
          _authService.firestore.collection('users').doc(uid),
          updates,
        );

        // Update role-specific collection (authors or readers)
        final roleCollection = _userRole == UserModels.UserRole.author
            ? 'authors'
            : 'readers';
        batch.update(
          _authService.firestore.collection(roleCollection).doc(uid),
          updates,
        );

        await batch.commit();
        _updateLocalUser(name: name, profileImage: profileImage);
      }
      _setLoading(false);
    } catch (e) {
      _handleError(e);
      _setLoading(false);
    }
  }

  // ==================== PRIVATE HELPERS ====================

  /// Set loading state and notify listeners
  void _setLoading(bool value) {
    if (_isLoading != value) {
      _isLoading = value;
      notifyListeners();
    }
  }

  /// Clear user data and reset state
  void _clearUser() {
    if (_currentUser != null || _userRole != null) {
      _currentUser = null;
      _userRole = null;
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Handle errors - only updates error message, not loading state
  void _handleError(dynamic error) {
    final message = error is AuthService.AuthException
        ? error.message
        : error.toString();

    if (_errorMessage != message) {
      _errorMessage = message;
      notifyListeners();
    }
  }

  /// Update local user model after successful profile update
  /// ✅ Update local user model after successful profile update
  /// (Compatible with Dart 2.19+)
  void _updateLocalUser({String? name, String? profileImage}) {
    if (_currentUser == null) return; // ✅ Safety check

    // ✅ TRADITIONAL CASTING (works with Dart 2.19+)
    if (_currentUser is Author) {
      final author = _currentUser as Author;
      _currentUser = author.copyWith(
        name: name ?? author.name,
        profileImage: profileImage ?? author.profileImage,
      );
    } else if (_currentUser is Reader) {
      final reader = _currentUser as Reader;
      _currentUser = reader.copyWith(
        name: name ?? reader.name,
        profileImage: profileImage ?? reader.profileImage,
      );
    }

    notifyListeners();
  }

  /// Convert service role to model role
  UserModels.UserRole? _convertUserRole(AuthService.UserRole? serviceRole) {
    if (serviceRole == null) return null;
    return serviceRole == AuthService.UserRole.author
        ? UserModels.UserRole.author
        : UserModels.UserRole.reader;
  }

  /// Convert model role to service role
  AuthService.UserRole? _convertToServiceRole(UserModels.UserRole? modelRole) {
    if (modelRole == null) return null;
    return modelRole == UserModels.UserRole.author
        ? AuthService.UserRole.author
        : AuthService.UserRole.reader;
  }

  // ==================== CLEANUP (CRITICAL) ====================

  /// ✅ Cancel subscriptions and clean up resources
  @override
  void dispose() {
    // ✅ Cancel auth state subscription to prevent memory leaks
    _authSubscription?.cancel();
    super.dispose();
  }
}
