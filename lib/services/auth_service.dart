import 'dart:developer' as developer;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import 'firebase_service.dart';

/// Authentication service for Apple.NET.
///
/// Wraps [FirebaseAuth] with Arabic error messages, user profile management,
/// and role-based access helpers. All methods are static for easy access
/// without instantiating the class.
class AuthService {
  // ---------------------------------------------------------------------------
  // Auth state
  // ---------------------------------------------------------------------------

  /// Stream of auth state changes (emits `null` when signed out).
  static Stream<User?> get authStateChanges => FirebaseService.auth.authStateChanges();

  /// Returns the currently signed-in user, or `null`.
  static Future<User?> getCurrentUser() async {
    try {
      return FirebaseService.auth.currentUser;
    } catch (e) {
      developer.log('getCurrentUser error: $e', name: 'AuthService');
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // Sign in / Register / Sign out
  // ---------------------------------------------------------------------------

  /// Sign in with [email] and [password].
  ///
  /// Throws a [FirebaseAuthException] with a localised Arabic message on
  /// failure.
  static Future<UserCredential> signIn(String email, String password) async {
    try {
      developer.log('Signing in: $email', name: 'AuthService');
      final credential = await FirebaseService.auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      developer.log('Sign-in successful: ${credential.user?.uid}', name: 'AuthService');
      return credential;
    } on FirebaseAuthException catch (e) {
      developer.log('Sign-in failed: ${e.code}', name: 'AuthService');
      throw _mapError(e);
    }
  }

  /// Register a new account and write the initial user profile to the
  /// Realtime Database.
  ///
  /// The profile is written to `users/{uid}` with the provided fields plus a
  /// default `role` of `"user"` and `balance` of `0`.
  static Future<UserCredential> register(
    String email,
    String password,
    String displayName, {
    String? phone,
    String? provinceId,
    String? provinceName,
    String? district,
  }) async {
    try {
      developer.log('Registering: $email', name: 'AuthService');
      final credential = await FirebaseService.auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final uid = credential.user!.uid;

      // Update FirebaseAuth display name.
      await credential.user!.updateDisplayName(displayName);

      // Write user profile to RTDB.
      final now = ServerValue.timestamp;
      await FirebaseService.ref('users/$uid').set({
        'uid': uid,
        'email': email.trim(),
        'displayName': displayName,
        'phone': phone ?? '',
        'provinceId': provinceId ?? '',
        'provinceName': provinceName ?? '',
        'district': district ?? '',
        'role': 'user',
        'balance': 0,
        'createdAt': now,
        'updatedAt': now,
      });

      developer.log('Registration successful: $uid', name: 'AuthService');
      return credential;
    } on FirebaseAuthException catch (e) {
      developer.log('Registration failed: ${e.code}', name: 'AuthService');
      throw _mapError(e);
    }
  }

  /// Sign out the current user.
  static Future<void> signOut() async {
    try {
      await FirebaseService.auth.signOut();
      developer.log('Signed out.', name: 'AuthService');
    } catch (e) {
      developer.log('Sign-out error: $e', name: 'AuthService');
      rethrow;
    }
  }

  /// Send a password-reset email to [email].
  static Future<void> resetPassword(String email) async {
    try {
      await FirebaseService.auth.sendPasswordResetEmail(email: email.trim());
      developer.log('Password reset email sent to: $email', name: 'AuthService');
    } on FirebaseAuthException catch (e) {
      developer.log('Reset password failed: ${e.code}', name: 'AuthService');
      throw _mapError(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Profile / Role
  // ---------------------------------------------------------------------------

  /// Read the role stored at `users/{uid}/role`.
  static Future<String> getUserRole(String uid) async {
    try {
      final snapshot = await FirebaseService.ref('users/$uid/role').get();
      if (snapshot.exists) {
        return snapshot.value as String? ?? 'user';
      }
      return 'user';
    } catch (e) {
      developer.log('getUserRole error: $e', name: 'AuthService');
      return 'user';
    }
  }

  /// Update the current user's profile both in FirebaseAuth and the RTDB.
  static Future<void> updateUserProfile({
    String? displayName,
    String? phone,
    String? provinceId,
    String? provinceName,
    String? district,
    String? photoURL,
  }) async {
    try {
      final user = FirebaseService.auth.currentUser;
      if (user == null) throw Exception('No authenticated user.');

      // FirebaseAuth profile update.
      if (displayName != null || photoURL != null) {
        await user.updateDisplayName(displayName);
        if (photoURL != null) {
          await user.updatePhotoURL(photoURL);
        }
      }

      // RTDB profile update.
      final Map<String, dynamic> updates = {};
      if (displayName != null) updates['displayName'] = displayName;
      if (phone != null) updates['phone'] = phone;
      if (provinceId != null) updates['provinceId'] = provinceId;
      if (provinceName != null) updates['provinceName'] = provinceName;
      if (district != null) updates['district'] = district;
      if (photoURL != null) updates['photoURL'] = photoURL;
      updates['updatedAt'] = ServerValue.timestamp;

      if (updates.isNotEmpty) {
        await FirebaseService.ref('users/${user.uid}').update(updates);
      }

      developer.log('Profile updated for: ${user.uid}', name: 'AuthService');
    } catch (e, st) {
      developer.log('updateUserProfile error: $e', name: 'AuthService', error: e, stackTrace: st);
      rethrow;
    }
  }

  /// Change the password of the currently signed-in user.
  ///
  /// Requires a recent sign-in; callers should re-authenticate first if
  /// needed.
  static Future<void> changePassword(String newPassword) async {
    try {
      final user = FirebaseService.auth.currentUser;
      if (user == null) throw Exception('No authenticated user.');
      await user.updatePassword(newPassword);
      developer.log('Password changed for: ${user.uid}', name: 'AuthService');
    } on FirebaseAuthException catch (e) {
      developer.log('changePassword failed: ${e.code}', name: 'AuthService');
      throw _mapError(e);
    }
  }

  /// Delete the currently signed-in user's account and remove their data from
  /// the RTDB.
  static Future<void> deleteAccount() async {
    try {
      final user = FirebaseService.auth.currentUser;
      if (user == null) throw Exception('No authenticated user.');

      final uid = user.uid;

      // Remove RTDB data first (best-effort).
      try {
        await FirebaseService.ref('users/$uid').remove();
      } catch (_) {
        developer.log('Failed to remove RTDB data for $uid – continuing with auth delete.', name: 'AuthService');
      }

      await user.delete();
      developer.log('Account deleted: $uid', name: 'AuthService');
    } on FirebaseAuthException catch (e) {
      developer.log('deleteAccount failed: ${e.code}', name: 'AuthService');
      throw _mapError(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Arabic error mapping
  // ---------------------------------------------------------------------------

  /// Map a [FirebaseAuthException] code to a human-readable Arabic message.
  static FirebaseAuthException _mapError(FirebaseAuthException e) {
    final message = _arabicMessages[e.code] ?? _arabicMessages['default']!;
    return FirebaseAuthException(
      code: e.code,
      message: message,
      email: e.email,
      credential: e.credential,
    );
  }

  static const Map<String, String> _arabicMessages = {
    'invalid-email': 'البريد الإلكتروني غير صالح',
    'user-disabled': 'تم تعطيل هذا الحساب',
    'user-not-found': 'لا يوجد حساب بهذا البريد',
    'wrong-password': 'كلمة المرور غير صحيحة',
    'email-already-in-use': 'البريد الإلكتروني مستخدم بالفعل',
    'weak-password': 'كلمة المرور ضعيفة (6 أحرف على الأقل)',
    'too-many-requests': 'محاولات كثيرة، حاول لاحقاً',
    'network-request-failed': 'خطأ في الاتصال بالإنترنت',
    'default': 'حدث خطأ غير متوقع',
  };
}
