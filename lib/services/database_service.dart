import 'dart:developer' as developer;

import 'package:firebase_database/firebase_database.dart';

import 'firebase_service.dart';

/// Generic Realtime Database CRUD service.
class DatabaseService {
  /// Watch a single object at [path] and deserialize every change.
  static Stream<T?> watch<T>(
    String path,
    T Function(Map<String, dynamic>) fromMap,
  ) {
    developer.log('watch: $path', name: 'DatabaseService');
    return FirebaseService.ref(path).onValue.map((event) {
      final snapshot = event.snapshot;
      if (!snapshot.exists || snapshot.value == null) return null;
      try {
        final map = castMap(snapshot.value);
        return fromMap(map);
      } catch (e, st) {
        developer.log('watch error at $path: $e', name: 'DatabaseService', error: e, stackTrace: st);
        return null;
      }
    });
  }

  /// Read a single object at [path] once.
  static Future<T?> get<T>(
    String path,
    T Function(Map<String, dynamic>) fromMap,
  ) async {
    try {
      developer.log('get: $path', name: 'DatabaseService');
      final snapshot = await FirebaseService.ref(path).get();
      if (!snapshot.exists || snapshot.value == null) return null;
      final map = castMap(snapshot.value);
      return fromMap(map);
    } catch (e, st) {
      developer.log('get error at $path: $e', name: 'DatabaseService', error: e, stackTrace: st);
      rethrow;
    }
  }

  /// Watch a list of objects under [path].
  static Stream<List<T>> watchList<T>(
    String path,
    T Function(Map<String, dynamic>) fromMap,
  ) {
    developer.log('watchList: $path', name: 'DatabaseService');
    return FirebaseService.ref(path).onValue.map((event) {
      final snapshot = event.snapshot;
      if (!snapshot.exists || snapshot.value == null) return <T>[];

      final List<T> items = [];
      if (snapshot.value is Map) {
        for (final entry in (snapshot.value as Map).entries) {
          try {
            final map = castMap(entry.value);
            items.add(fromMap(map));
          } catch (e) {
            developer.log('watchList: skipping item at ${entry.key}: $e', name: 'DatabaseService');
          }
        }
      } else if (snapshot.value is List) {
        for (int i = 0; i < (snapshot.value as List).length; i++) {
          final item = (snapshot.value as List)[i];
          if (item == null) continue;
          try {
            final map = castMap(item);
            items.add(fromMap(map));
          } catch (e) {
            developer.log('watchList: skipping item at index $i: $e', name: 'DatabaseService');
          }
        }
      }
      return items;
    });
  }

  /// Read a list of objects under [path] once.
  static Future<List<T>> getList<T>(
    String path,
    T Function(Map<String, dynamic>) fromMap,
  ) async {
    try {
      developer.log('getList: $path', name: 'DatabaseService');
      final snapshot = await FirebaseService.ref(path).get();
      if (!snapshot.exists || snapshot.value == null) return <T>[];

      final List<T> items = [];
      if (snapshot.value is Map) {
        for (final entry in (snapshot.value as Map).entries) {
          try {
            final map = castMap(entry.value);
            items.add(fromMap(map));
          } catch (e) {
            developer.log('getList: skipping item at ${entry.key}: $e', name: 'DatabaseService');
          }
        }
      } else if (snapshot.value is List) {
        for (int i = 0; i < (snapshot.value as List).length; i++) {
          final item = (snapshot.value as List)[i];
          if (item == null) continue;
          try {
            final map = castMap(item);
            items.add(fromMap(map));
          } catch (e) {
            developer.log('getList: skipping item at index $i: $e', name: 'DatabaseService');
          }
        }
      }
      return items;
    } catch (e, st) {
      developer.log('getList error at $path: $e', name: 'DatabaseService', error: e, stackTrace: st);
      rethrow;
    }
  }

  /// Overwrite the data at [path] with [data].
  static Future<void> set(String path, Map<String, dynamic> data) async {
    try {
      developer.log('set: $path', name: 'DatabaseService');
      await FirebaseService.ref(path).set(data);
    } catch (e, st) {
      developer.log('set error at $path: $e', name: 'DatabaseService', error: e, stackTrace: st);
      rethrow;
    }
  }

  /// Merge [data] into the existing object at [path].
  static Future<void> update(String path, Map<String, dynamic> data) async {
    try {
      developer.log('update: $path', name: 'DatabaseService');
      await FirebaseService.ref(path).update(data);
    } catch (e, st) {
      developer.log('update error at $path: $e', name: 'DatabaseService', error: e, stackTrace: st);
      rethrow;
    }
  }

  /// Push a new child under [path] and return the generated key.
  static Future<String> push(String path, Map<String, dynamic> data) async {
    try {
      developer.log('push: $path', name: 'DatabaseService');
      final ref = FirebaseService.ref(path).push();
      await ref.set(data);
      return ref.key ?? '';
    } catch (e, st) {
      developer.log('push error at $path: $e', name: 'DatabaseService', error: e, stackTrace: st);
      rethrow;
    }
  }

  /// Delete the data at [path].
  static Future<void> delete(String path) async {
    try {
      developer.log('delete: $path', name: 'DatabaseService');
      await FirebaseService.ref(path).remove();
    } catch (e, st) {
      developer.log('delete error at $path: $e', name: 'DatabaseService', error: e, stackTrace: st);
      rethrow;
    }
  }

  /// Cast a dynamic value from RTDB into `Map<String, dynamic>`.
  static Map<String, dynamic> castMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map<String, dynamic>(
        (k, v) => MapEntry(k.toString(), v),
      );
    }
    throw FormatException('Cannot cast ${value.runtimeType} to Map<String, dynamic>');
  }
}
