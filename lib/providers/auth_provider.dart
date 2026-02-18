import 'package:flutter/foundation.dart';
import 'package:pixelpost_using_flutter/models/author.dart';
import 'package:pixelpost_using_flutter/models/user.dart' as UserModels;
import 'package:pixelpost_using_flutter/models/reader.dart';
import 'package:pixelpost_using_flutter/services/auth/authentication_service.dart'
    as AuthService;

class AuthProvider extends ChangeNotifier {
  UserModels.User? _currentUser;
  UserModels.UserRole? _userRole;
  bool _isLoading = false;
  String? _errorMessage;
  final AuthService.AuthenticationService _authService;

  AuthProvider(this._authService);

  // Getters
  UserModels.User? get currentUser => _currentUser;
  UserModels.UserRole? get userRole => _userRole;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _currentUser != null;
  bool get isAuthor => _userRole == UserModels.UserRole.author;
  bool get isReader => _userRole == UserModels.UserRole.reader;

  // 🔥 NEW: Initialize method for main.dart
  Future<void> initialize() async {
    listenToAuthState();
    await checkAuthStatus();
  }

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

      final role = await _authService.getUserRole(user.uid);
      final userData = await _authService.getUserData(user.uid);

      if (userData == null || role == null) {
        throw AuthService.AuthException('User data not found');
      }

      _currentUser = role == AuthService.UserRole.author
          ? Author.fromMap(userData, documentId: user.uid)
          : Reader.fromMap(userData, documentId: user.uid);

      _userRole = _convertUserRole(role);
      _setLoading(false);
      return true;
    } catch (e) {
      _handleError(e);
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
      return false;
    } catch (e) {
      _handleError(e);
      return false;
    }
  }

  /// Listen to auth state changes
  void listenToAuthState() {
    _authService.authStateChanges.listen(
      (user) async {
        if (user == null) {
          _clearUser();
          return;
        }

        try {
          await user.reload();
          final isVerified = await _authService.isUserVerified();

          if (!isVerified) {
            _clearUser();
            return;
          }

          final role = await _authService.getUserRole(user.uid);
          final userData = await _authService.getUserData(user.uid);

          if (userData == null || role == null) {
            _clearUser();
            return;
          }

          _currentUser = role == AuthService.UserRole.author
              ? Author.fromMap(userData, documentId: user.uid)
              : Reader.fromMap(userData, documentId: user.uid);

          _userRole = _convertUserRole(role);
          notifyListeners();
        } catch (e) {
          _handleError(e);
        }
      },
      onError: (error) {
        _handleError(error);
      },
    );
  }

  /// Check auth status on app start
  Future<void> checkAuthStatus() async {
    _setLoading(true);

    try {
      final currentUser = _authService.currentUser;

      if (currentUser == null) {
        _clearUser();
        return;
      }

      await currentUser.reload();
      final isVerified = await _authService.isUserVerified();

      if (!isVerified) {
        _clearUser();
        return;
      }

      final role = await _authService.getUserRole(currentUser.uid);
      final userData = await _authService.getUserData(currentUser.uid);

      if (userData == null || role == null) {
        _clearUser();
        return;
      }

      _currentUser = role == AuthService.UserRole.author
          ? Author.fromMap(userData, documentId: currentUser.uid)
          : Reader.fromMap(userData, documentId: currentUser.uid);

      _userRole = _convertUserRole(role);
    } catch (e) {
      _handleError(e);
      _clearUser();
    } finally {
      _setLoading(false);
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

  /// Update user profile
  Future<void> updateProfile({String? name, String? profileImage}) async {
    if (_currentUser == null) return;

    _setLoading(true);

    try {
      if (name != null) {
        await _authService.currentUser?.updateDisplayName(name);
      }

      final updates = <String, dynamic>{};
      if (name != null) updates['name'] = name;
      if (profileImage != null) updates['profileImage'] = profileImage;

      if (updates.isEmpty) {
        _setLoading(false);
        return;
      }

      final batch = _authService.firestore.batch();
      final uid = _currentUser!.id;

      batch.update(
        _authService.firestore.collection('users').doc(uid),
        updates,
      );

      if (_userRole == UserModels.UserRole.author) {
        batch.update(
          _authService.firestore.collection('authors').doc(uid),
          updates,
        );
      } else {
        batch.update(
          _authService.firestore.collection('readers').doc(uid),
          updates,
        );
      }

      await batch.commit();

      _updateLocalUser(name: name, profileImage: profileImage);
      _setLoading(false);
    } catch (e) {
      _handleError(e);
    }
  }

  // PRIVATE HELPERS
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _clearUser() {
    _currentUser = null;
    _userRole = null;
    _isLoading = false;
    notifyListeners();
  }

  void _handleError(dynamic error) {
    _errorMessage = error is AuthService.AuthException
        ? error.message
        : error.toString();
    _isLoading = false;
    notifyListeners();
  }

  void _updateLocalUser({String? name, String? profileImage}) {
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

  UserModels.UserRole? _convertUserRole(AuthService.UserRole? serviceRole) {
    if (serviceRole == null) return null;
    return serviceRole == AuthService.UserRole.author
        ? UserModels.UserRole.author
        : UserModels.UserRole.reader;
  }

  AuthService.UserRole? _convertToServiceRole(UserModels.UserRole? modelRole) {
    if (modelRole == null) return null;
    return modelRole == UserModels.UserRole.author
        ? AuthService.UserRole.author
        : AuthService.UserRole.reader;
  }
}
