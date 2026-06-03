import 'dart:developer' as developer;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

/// Central Firebase initialization and configuration service.
///
/// Provides singleton access to [FirebaseAuth] and [FirebaseDatabase] instances,
/// along with a convenience [ref] method for obtaining database references.
class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();
  factory FirebaseService() => _instance;
  FirebaseService._internal();

  static bool _initialized = false;

  /// Whether Firebase has been successfully initialized.
  static bool get isInitialized => _initialized;

  /// Auth instance – use throughout the app instead of importing FirebaseAuth
  /// everywhere.
  static FirebaseAuth get auth => FirebaseAuth.instance;

  /// Realtime Database instance.
  static FirebaseDatabase get database => FirebaseDatabase.instance;

  /// Initialize Firebase with the project-specific options.
  ///
  /// Must be called once before any other Firebase interaction, typically in
  /// `main()` before `runApp()`.
  static Future<void> initialize() async {
    if (_initialized) {
      developer.log('Firebase already initialized – skipping.', name: 'FirebaseService');
      return;
    }

    try {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: 'AIzaSyBAhuybF3tz1oh6j9HtNfhyo52tAX_t-_4',
          authDomain: 'apple-net-df0e7.firebaseapp.com',
          databaseURL: 'https://apple-net-df0e7-default-rtdb.firebaseio.com',
          projectId: 'apple-net-df0e7',
          storageBucket: 'apple-net-df0e7.firebasestorage.app',
          messagingSenderId: '910060697351',
          appId: '1:910060697351:android:177b0075a87ca0cb5ab7a2',
        ),
      );

      // Enable disk persistence so offline reads work.
      FirebaseDatabase.instance.setPersistenceEnabled(true);
      // Keep a local cache of 10 MB.
      FirebaseDatabase.instance.setPersistenceCacheSizeBytes(10 * 1024 * 1024);

      _initialized = true;
      developer.log('Firebase initialized successfully.', name: 'FirebaseService');
    } catch (e, st) {
      developer.log(
        'Firebase initialization failed: $e',
        name: 'FirebaseService',
        error: e,
        stackTrace: st,
      );
      rethrow;
    }
  }

  /// Returns a [DatabaseReference] for the given [path].
  ///
  /// Example:
  /// ```dart
  /// final userRef = FirebaseService.ref('users/abc123');
  /// ```
  static DatabaseReference ref(String path) => FirebaseDatabase.instance.ref(path);
}
