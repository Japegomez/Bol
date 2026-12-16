import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/local_db/database_key.dart';

/// Behaves like flutter_secure_storage 10 on iOS: lookups filter by the
/// accessibility they receive, but it does not make an item unique.
class _FakeKeychain {
  final items = <String, ({String value, String accessibility})>{};

  Future<Object?> handle(MethodCall call) async {
    final args = call.arguments as Map;
    final key = args['key'] as String;
    final accessibility = (args['options'] as Map)['accessibility'] as String?;
    final item = items[key];
    final matches =
        item != null &&
        (accessibility == null || accessibility == item.accessibility);

    switch (call.method) {
      case 'read':
        return matches ? item.value : null;
      case 'write':
        if (item != null && !matches) {
          throw PlatformException(
            code: 'Unexpected security result code',
            message: 'Code: -25299',
            details: -25299,
          );
        }
        items[key] = (
          value: args['value'] as String,
          accessibility: accessibility ?? 'unlocked',
        );
        return null;
    }
    throw UnimplementedError(call.method);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const entry = 'meal_planner.db_key';
  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late _FakeKeychain keychain;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    DatabaseKey.debugReset();
    keychain = _FakeKeychain();
    messenger.setMockMethodCallHandler(channel, keychain.handle);
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(channel, null);
  });

  for (final accessibility in ['unlocked', 'first_unlock_this_device']) {
    test('reuses a key stored as $accessibility', () async {
      keychain.items[entry] = (value: 'old', accessibility: accessibility);
      expect(await DatabaseKey.getOrCreate(), 'old');
      expect(keychain.items[entry]!.value, 'old');
    });
  }

  test('creates a key readable after the first unlock', () async {
    final key = await DatabaseKey.getOrCreate();
    expect(keychain.items[entry], (
      value: key,
      accessibility: 'first_unlock_this_device',
    ));
  });
}
