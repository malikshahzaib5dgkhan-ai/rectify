import 'package:flutter/material.dart';
import '../models/user.dart';
import '../services/firebase_service.dart';

class AuthProvider extends ChangeNotifier {
  // State variables
  User? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isAuthenticated = false;
  final FirebaseService _firebaseService = FirebaseService();

  // Getters
  User? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _isAuthenticated;
  String? get userRole => _currentUser?.role;

  AuthProvider() {
    _initializeAuthState();
  }

  /// Initialize auth state on app startup - with minimal operations
  void _initializeAuthState() {
    try {
      // Listen without calling Firestore initially to avoid platform channel issues
      _firebaseService.currentAuthUser; // Just check if user exists
      
      // Set up stream listener for future changes
      _firebaseService.getCurrentUserStream().listen(
        (user) {
          if (user != null) {
            _currentUser = user;
            _isAuthenticated = true;
          } else {
            _currentUser = null;
            _isAuthenticated = false;
          }
          notifyListeners();
        },
        onError: (error) {
          // Log but don't crash
          debugPrint('Auth stream error: $error');
        },
      );
    } catch (e) {
      debugPrint('Failed to initialize auth: $e');
    }
  }

  /// Login with Firebase
  Future<bool> login(String email, String password) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      await _firebaseService.loginUser(email, password);

      // Fetch user data from Firestore
      final user = await _firebaseService.getCurrentUser();
      _currentUser = user;
      _isAuthenticated = user != null;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _parseErrorMessage(e.toString());
      _isLoading = false;
      _isAuthenticated = false;
      notifyListeners();
      return false;
    }
  }

  /// Signup with Firebase
  Future<bool> signup(
    String name,
    String email,
    String phone,
    String password,
    String role,
  ) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      // Validate inputs
      if (!email.contains('@')) {
        throw Exception('Invalid email format');
      }

      if (password.length < 6) {
        throw Exception('Password must be at least 6 characters');
      }

      if (name.isEmpty) {
        throw Exception('Name cannot be empty');
      }

      if (phone.isEmpty) {
        throw Exception('Phone cannot be empty');
      }

      // Register user in Firebase
      await _firebaseService.registerUser(email, password, name, phone, role);

      // Fetch user data
      final user = await _firebaseService.getCurrentUser();
      _currentUser = user;
      _isAuthenticated = user != null;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _parseErrorMessage(e.toString());
      _isLoading = false;
      _isAuthenticated = false;
      notifyListeners();
      return false;
    }
  }

  /// Update user profile
  Future<bool> updateProfile({
    String? name,
    String? phone,
    String? bio,
    String? profileImage,
  }) async {
    try {
      if (_currentUser == null) {
        throw Exception('No user logged in');
      }

      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      await _firebaseService.updateUserProfile(
        userId: _currentUser!.id,
        name: name,
        phone: phone,
        bio: bio,
        profileImage: profileImage,
      );

      // Refresh user data
      final user = await _firebaseService.getCurrentUser();
      _currentUser = user;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _parseErrorMessage(e.toString());
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Logout user
  Future<void> logout() async {
    try {
      await _firebaseService.logoutUser();
      _currentUser = null;
      _isAuthenticated = false;
      _errorMessage = null;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Logout failed: ${e.toString()}';
      notifyListeners();
    }
  }

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Parse Firebase error messages
  String _parseErrorMessage(String error) {
    if (error.contains('user-not-found')) {
      return 'User not found. Please check your email.';
    } else if (error.contains('wrong-password')) {
      return 'Incorrect password. Please try again.';
    } else if (error.contains('email-already-in-use')) {
      return 'Email already in use. Please try a different email.';
    } else if (error.contains('weak-password')) {
      return 'Password is too weak. Please use a stronger password.';
    } else if (error.contains('invalid-email')) {
      return 'Invalid email format.';
    } else if (error.contains('network-request-failed')) {
      return 'Network error. Please check your connection.';
    } else if (error.contains('invalid-api-key')) {
      return 'Firebase configuration error.';
    }
    return error;
  }
}
