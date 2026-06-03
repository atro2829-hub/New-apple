import 'dart:developer' as developer;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';

/// Provider that wraps [AuthService] for reactive state management.
///
/// Listens to Firebase auth state changes, fetches the user profile from RTDB,
/// and exposes convenience getters for the current user's role, name, etc.
class AuthProvider extends ChangeNotifier {
  User? _firebaseUser;
  AppUser? _appUser;
  bool _isLoading = true;
  String? _error;

  // -----------------------------------------------------------------------
  // Getters
  // -----------------------------------------------------------------------

  /// The current Firebase user (null when signed out).
  User? get firebaseUser => _firebaseUser;

  /// The full application user profile from RTDB (null when signed out).
  AppUser? get appUser => _appUser;

  /// Whether the provider is currently loading (e.g. fetching profile).
  bool get isLoading => _isLoading;

  /// The last error message, if any.
  String? get error => _error;

  /// Whether a user is currently signed in.
  bool get isLoggedIn => _firebaseUser != null;

  /// The current user's display name, or an empty string.
  String get displayName => _appUser?.displayName ?? _firebaseUser?.displayName ?? '';

  /// The current user's email, or an empty string.
  String get email => _appUser?.email ?? _firebaseUser?.email ?? '';

  /// The current user's role.
  UserRole get role => _appUser?.role ?? UserRole.user;

  /// Whether the current user is an admin.
  bool get isAdmin => role == UserRole.admin;

  /// Whether the current user is a network manager.
  bool get isNetworkManager => role == UserRole.networkManager;

  /// Whether the current user has an elevated role (admin or network_manager).
  bool get isElevated => isAdmin || isNetworkManager;

  /// The current user's balance.
  double get balance => _appUser?.balance ?? 0.0;

  /// The current user's UID, or empty string.
  String get uid => _firebaseUser?.uid ?? '';

  // -----------------------------------------------------------------------
  // Initialization
  // -----------------------------------------------------------------------

  AuthProvider() {
    _init();
  }

  void _init() {
    _isLoading = true;
    notifyListeners();

    AuthService.authStateChanges.listen(
      _onAuthStateChanged,
      onError: (e) {
        developer.log('Auth state stream error: $e', name: 'AuthProvider');
        _isLoading = false;
        _error = 'خطأ في حالة المصادقة';
        notifyListeners();
      },
    );
  }

  Future<void> _onAuthStateChanged(User? user) async {
    _firebaseUser = user;
    _error = null;

    if (user != null) {
      try {
        await _fetchUserProfile(user.uid);
      } catch (e) {
        developer.log('Failed to fetch user profile: $e', name: 'AuthProvider');
        _error = 'فشل تحميل بيانات المستخدم';
      }
    } else {
      _appUser = null;
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Fetch the user profile from RTDB.
  Future<void> _fetchUserProfile(String uid) async {
    final appUser = await DatabaseService.get<AppUser>(
      'users/$uid',
      (map) => AppUser.fromMap(map),
    );
    _appUser = appUser;
  }

  /// Refresh the user profile from RTDB (e.g. after an update).
  Future<void> refreshProfile() async {
    if (_firebaseUser == null) return;
    try {
      await _fetchUserProfile(_firebaseUser!.uid);
      notifyListeners();
    } catch (e) {
      developer.log('refreshProfile error: $e', name: 'AuthProvider');
    }
  }

  // -----------------------------------------------------------------------
  // Auth actions
  // -----------------------------------------------------------------------

  /// Sign in with [email] and [password].
  Future<bool> signIn(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final credential = await AuthService.signIn(email, password);
      _firebaseUser = credential.user;
      if (_firebaseUser != null) {
        await _fetchUserProfile(_firebaseUser!.uid);
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'حدث خطأ غير متوقع';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Register a new account.
  Future<bool> register(
    String email,
    String password,
    String displayName, {
    String? phone,
    String? provinceId,
    String? provinceName,
    String? district,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final credential = await AuthService.register(
        email,
        password,
        displayName,
        phone: phone,
        provinceId: provinceId,
        provinceName: provinceName,
        district: district,
      );
      _firebaseUser = credential.user;
      if (_firebaseUser != null) {
        await _fetchUserProfile(_firebaseUser!.uid);
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'حدث خطأ غير متوقع';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Sign out the current user.
  Future<void> signOut() async {
    try {
      await AuthService.signOut();
      _firebaseUser = null;
      _appUser = null;
      _error = null;
      notifyListeners();
    } catch (e) {
      _error = 'فشل تسجيل الخروج';
      notifyListeners();
    }
  }

  /// Send a password reset email.
  Future<bool> resetPassword(String email) async {
    _error = null;
    try {
      await AuthService.resetPassword(email);
      return true;
    } on FirebaseAuthException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'حدث خطأ غير متوقع';
      notifyListeners();
      return false;
    }
  }

  /// Update the user's location info in the profile.
  Future<bool> updateLocation({
    required String provinceId,
    required String provinceName,
    required String district,
  }) async {
    try {
      await AuthService.updateUserProfile(
        provinceId: provinceId,
        provinceName: provinceName,
        district: district,
      );
      await refreshProfile();
      return true;
    } catch (e) {
      _error = 'فشل تحديث الموقع';
      notifyListeners();
      return false;
    }
  }
}
