import 'package:flutter/material.dart';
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

  // Login method
  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = await _authService.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // FIXED: Removed user.uid argument
      final isVerified = await _authService.isUserVerified();

      if (!isVerified) {
        throw AuthService.AuthException(
          'Please verify your email before logging in.',
        );
      }

      // Get user role and data
      final role = await _authService.getUserRole(user.uid);
      final userData = await _authService.getUserData(user.uid);

      if (userData != null && role != null) {
        _currentUser = role == AuthService.UserRole.author
            ? Author.fromMap(userData)
            : Reader.fromMap(userData);
        _userRole = _convertUserRole(role);
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e is AuthService.AuthException ? e.message : e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Register method
  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required UserModels.UserRole role,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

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

      // We do NOT set _currentUser here.
      // The 'listenToAuthState' will handle the login once verified.

      _isLoading = false;
      notifyListeners();
      return true;
    } on AuthService.AuthException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Listen to auth state changes
  void listenToAuthState() {
    _authService.authStateChanges
        .listen((user) async {
          if (user != null) {
            // Reload user to ensure we have the latest verification token from Firebase
            await user.reload();

            // FIXED: Removed user.uid argument
            final isVerified = await _authService.isUserVerified();

            if (isVerified) {
              final role = await _authService.getUserRole(user.uid);
              final userData = await _authService.getUserData(user.uid);

              if (userData != null && role != null) {
                _currentUser = role == AuthService.UserRole.author
                    ? Author.fromMap(userData)
                    : Reader.fromMap(userData);
                _userRole = _convertUserRole(role);
              }
            } else {
              // User exists but is not verified
              _currentUser = null;
              _userRole = null;
            }
          } else {
            _currentUser = null;
            _userRole = null;
          }
          notifyListeners();
        })
        .onError((error) {
          _errorMessage = error.toString();
          _currentUser = null;
          _userRole = null;
          notifyListeners();
        });
  }

  // Check if user session exists (on app start) - REQUIRED METHOD
  Future<void> checkAuthStatus() async {
    _isLoading = true;
    notifyListeners();

    try {
      final currentUser = _authService.currentUser;

      if (currentUser != null) {
        // Reload to get latest verification status
        await currentUser.reload();

        // FIXED: Removed currentUser.uid argument
        final isVerified = await _authService.isUserVerified();

        if (!isVerified) {
          _currentUser = null;
          _userRole = null;
        } else {
          final role = await _authService.getUserRole(currentUser.uid);
          final userData = await _authService.getUserData(currentUser.uid);

          if (userData != null && role != null) {
            if (role == AuthService.UserRole.author) {
              _currentUser = Author.fromMap(userData);
            } else {
              _currentUser = Reader.fromMap(userData);
            }
            _userRole = _convertUserRole(role);
          }
        }
      } else {
        _currentUser = null;
        _userRole = null;
      }
    } catch (e) {
      _errorMessage = e is AuthService.AuthException ? e.message : e.toString();
      _currentUser = null;
      _userRole = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Logout method - REQUIRED METHOD
  Future<void> logout() async {
    try {
      await _authService.signOut();
      _currentUser = null;
      _userRole = null;
      _errorMessage = null;
      notifyListeners();
    } catch (e) {
      _errorMessage = e is AuthService.AuthException ? e.message : e.toString();
      notifyListeners();
    }
  }

  // Update user profile - REQUIRED METHOD
  Future<void> updateProfile({String? name, String? profileImage}) async {
    if (_currentUser == null) return;

    try {
      // Update in Firebase Auth if name changed
      if (name != null) {
        await _authService.currentUser?.updateDisplayName(name);
      }

      // Update in Firestore using public accessor
      final updates = <String, dynamic>{};
      if (name != null) updates['name'] = name;
      if (profileImage != null) updates['profileImage'] = profileImage;

      if (updates.isNotEmpty) {
        await _authService.firestore
            .collection('users')
            .doc(_currentUser!.id)
            .update(updates);

        // Update in role-specific collection
        if (_userRole == UserModels.UserRole.author) {
          await _authService.firestore
              .collection('authors')
              .doc(_currentUser!.id)
              .update(updates);
        } else {
          await _authService.firestore
              .collection('readers')
              .doc(_currentUser!.id)
              .update(updates);
        }

        // Update local state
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
      }

      notifyListeners();
    } catch (e) {
      _errorMessage = e is AuthService.AuthException ? e.message : e.toString();
      notifyListeners();
    }
  }

  // Helper _convertUserRole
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

// import 'package:flutter/material.dart';
// import 'package:pixelpost_using_flutter/models/author.dart';
// import 'package:pixelpost_using_flutter/models/user.dart';
// import 'package:pixelpost_using_flutter/models/reader.dart';

// class AuthProvider extends ChangeNotifier {
//   User? _currentUser;
//   UserRole? _userRole;
//   bool _isLoading = false;
//   String? _errorMessage;

//   // Getters
//   User? get currentUser => _currentUser;
//   UserRole? get userRole => _userRole;
//   bool get isLoading => _isLoading;
//   String? get errorMessage => _errorMessage;
//   bool get isAuthenticated => _currentUser != null;
//   bool get isAuthor => _userRole == UserRole.author;
//   bool get isReader => _userRole == UserRole.reader;

//   // Login method
//   Future<bool> login(String email, String password) async {
//     try {
//       final user = await _authService.signInWithEmailAndPassword(
//         email: email,
//         password: password,
//       );

//       // Get user role from Firestore
//       final role = await _authService.getUserRole(user.uid);
//       final userData = await _authService.getUserData(user.uid);

//       if (role == UserRole.author) {
//         _currentUser = Author.fromMap(userData!);
//       } else {
//         _currentUser = Reader.fromMap(userData!);
//       }

//       _userRole = role;
//       notifyListeners();
//       return true;
//     } catch (e) {
//       // Handle error
//       return false;
//     }
//   }

//   // Register method
//   Future<bool> register({
//     required String name,
//     required String email,
//     required String password,
//     required UserRole role,
//   }) async {
//     _isLoading = true;
//     _errorMessage = null;
//     notifyListeners();

//     try {
//       // TODO: Create user in Firebase Auth
//       // TODO: Create user document in Firestore

//       await Future.delayed(const Duration(seconds: 2));

//       _userRole = role;
//       if (role == UserRole.author) {
//         _currentUser = Author(
//           id: 'newuser123',
//           name: name,
//           email: email,
//           joinedDate: DateTime.now(),
//         );
//       } else {
//         _currentUser = Reader(
//           id: 'newuser123',
//           name: name,
//           email: email,
//           joinedDate: DateTime.now(),
//         );
//       }

//       _isLoading = false;
//       notifyListeners();
//       return true;
//     } catch (e) {
//       _errorMessage = e.toString();
//       _isLoading = false;
//       notifyListeners();
//       return false;
//     }
//   }

//   // Logout method
//   Future<void> logout() async {
//     _currentUser = null;
//     _userRole = null;
//     _errorMessage = null;
//     notifyListeners();
//   }

//   // Update user profile
//   Future<void> updateProfile({String? name, String? profileImage}) async {
//     if (_currentUser == null) return;

//     try {
//       // TODO: Update in database

//       if (_currentUser is Author) {
//         final author = _currentUser as Author;
//         _currentUser = author.copyWith(
//           name: name ?? author.name,
//           profileImage: profileImage ?? author.profileImage,
//         );
//       } else if (_currentUser is Reader) {
//         final reader = _currentUser as Reader;
//         _currentUser = reader.copyWith(
//           name: name ?? reader.name,
//           profileImage: profileImage ?? reader.profileImage,
//         );
//       }

//       notifyListeners();
//     } catch (e) {
//       _errorMessage = e.toString();
//       notifyListeners();
//     }
//   }

//   // Check if user session exists (on app start)
//   Future<void> checkAuthStatus() async {
//     _isLoading = true;
//     notifyListeners();

//     try {
//       // TODO: Check SharedPreferences or Firebase Auth state
//       // If session exists, fetch user data

//       await Future.delayed(const Duration(seconds: 1));

//       // Mock: No session found
//       _currentUser = null;
//       _userRole = null;
//     } catch (e) {
//       _errorMessage = e.toString();
//     } finally {
//       _isLoading = false;
//       notifyListeners();
//     }
//   }
// }
