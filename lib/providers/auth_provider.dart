// 1. AUTH PROVIDER - Manages authentication and user role
import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/models/author.dart';
import 'package:pixelpost_using_flutter/models/user.dart';
import 'package:pixelpost_using_flutter/models/reader.dart';

class AuthProvider extends ChangeNotifier {
  User? _currentUser;
  UserRole? _userRole;
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  User? get currentUser => _currentUser;
  UserRole? get userRole => _userRole;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _currentUser != null;
  bool get isAuthor => _userRole == UserRole.author;
  bool get isReader => _userRole == UserRole.reader;

  // Login method
  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // TODO: Replace with your actual authentication logic
      // Example: Firebase Auth
      // final userCredential = await FirebaseAuth.instance
      //     .signInWithEmailAndPassword(email: email, password: password);

      // For now, simulate API call
      await Future.delayed(const Duration(seconds: 2));

      // Fetch user data from database based on email
      // This is mock data - replace with actual database call
      _userRole = UserRole.reader; // or UserRole.author based on database

      if (_userRole == UserRole.author) {
        _currentUser = Author(
          id: 'user123',
          name: 'John Doe',
          email: email,
          joinedDate: DateTime.now(),
        );
      } else {
        _currentUser = Reader(
          id: 'user123',
          name: 'Jane Doe',
          email: email,
          joinedDate: DateTime.now(),
        );
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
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
    required UserRole role,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // TODO: Create user in Firebase Auth
      // TODO: Create user document in Firestore

      await Future.delayed(const Duration(seconds: 2));

      _userRole = role;
      if (role == UserRole.author) {
        _currentUser = Author(
          id: 'newuser123',
          name: name,
          email: email,
          joinedDate: DateTime.now(),
        );
      } else {
        _currentUser = Reader(
          id: 'newuser123',
          name: name,
          email: email,
          joinedDate: DateTime.now(),
        );
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Logout method
  Future<void> logout() async {
    _currentUser = null;
    _userRole = null;
    _errorMessage = null;
    notifyListeners();
  }

  // Update user profile
  Future<void> updateProfile({String? name, String? profileImage}) async {
    if (_currentUser == null) return;

    try {
      // TODO: Update in database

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
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  // Check if user session exists (on app start)
  Future<void> checkAuthStatus() async {
    _isLoading = true;
    notifyListeners();

    try {
      // TODO: Check SharedPreferences or Firebase Auth state
      // If session exists, fetch user data

      await Future.delayed(const Duration(seconds: 1));

      // Mock: No session found
      _currentUser = null;
      _userRole = null;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
