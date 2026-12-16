import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Manages the per-install encryption key for the local drift database.
///
/// The key is generated once, stored in the platform keystore/keychain via
/// flutter_secure_storage, and reused across launches. Losing the key (e.g.
/// after a factory reset or OS keychain wipe) means the local database can
/// no longer be decrypted; the app must recreate it from the server.
abstract final class DatabaseKey {
  static const _key = 'meal_planner.db_key';
  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  /// Finds the key whatever its accessibility. Early builds stored it as
  /// `unlocked`, and version 10 of the plugin only returns items that match the
  /// requested one; creating a new key then fails with errSecDuplicateItem.
  static const _anyKeychainItem = IOSOptions(accessibility: null);

  @visibleForTesting
  static const legacyChannel = MethodChannel(
    'com.japegomez.meal_planner/legacy_database_key',
  );

  static String? _cached;
  static Future<String>? _inflight;

  @visibleForTesting
  static void debugReset() {
    _cached = null;
    _inflight = null;
  }

  /// The key as flutter_secure_storage 9 stored it on Android, where version
  /// 10 does not always migrate it (see LegacyDatabaseKey.kt).
  static Future<String?> _readLegacyKey() async {
    if (defaultTargetPlatform != TargetPlatform.android) return null;
    return legacyChannel.invokeMethod<String>('read');
  }

  /// Returns the existing key, or creates and persists a new 256-bit key.
  /// Concurrent callers share a single in-flight Future so only one
  /// initialization generates and writes the key.
  static Future<String> getOrCreate() {
    if (_cached != null) return Future.value(_cached);
    return _inflight ??= _getOrCreate();
  }

  static Future<String> _getOrCreate() async {
    try {
      final existing = await _storage.read(
        key: _key,
        iOptions: _anyKeychainItem,
      );
      if (existing != null && existing.isNotEmpty) {
        _cached = existing;
        return existing;
      }

      // Throws if an old key exists but cannot be read now: creating another
      // one would make the app delete the database it still opens.
      final legacy = await _readLegacyKey();
      if (legacy != null && legacy.isNotEmpty) {
        await _storage.write(key: _key, value: legacy);
        _cached = legacy;
        return legacy;
      }

      final random = Random.secure();
      final bytes = List<int>.generate(32, (_) => random.nextInt(256));
      final key = base64Url.encode(bytes);
      await _storage.write(key: _key, value: key);
      _cached = key;
      return key;
    } catch (e) {
      _inflight = null;
      rethrow;
    }
  }
}
