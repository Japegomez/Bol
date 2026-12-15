import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/local_db/database_key.dart';

const _entry = 'meal_planner.db_key';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late int legacyReads;

  void mockLegacyKey(String? Function() read) {
    messenger.setMockMethodCallHandler(DatabaseKey.legacyChannel, (call) async {
      legacyReads++;
      return read();
    });
  }

  Future<String?> stored() => const FlutterSecureStorage().read(key: _entry);

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    legacyReads = 0;
    DatabaseKey.debugReset();
    FlutterSecureStorage.setMockInitialValues({});
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(DatabaseKey.legacyChannel, null);
  });

  test('uses the current key without looking for the old one', () async {
    FlutterSecureStorage.setMockInitialValues({_entry: 'current'});
    mockLegacyKey(() => 'old');

    expect(await DatabaseKey.getOrCreate(), 'current');
    expect(legacyReads, 0);
  });

  test('recovers and stores the key saved by version 9', () async {
    mockLegacyKey(() => 'old');

    expect(await DatabaseKey.getOrCreate(), 'old');
    expect(await stored(), 'old');
  });

  test('does not replace an old key it could not read, and retries', () async {
    mockLegacyKey(() => throw PlatformException(code: 'legacy_key_error'));

    await expectLater(
      DatabaseKey.getOrCreate(),
      throwsA(isA<PlatformException>()),
    );
    expect(await stored(), isNull);

    mockLegacyKey(() => 'old');
    expect(await DatabaseKey.getOrCreate(), 'old');
  });

  test('creates a key when there is no old one', () async {
    mockLegacyKey(() => null);

    final key = await DatabaseKey.getOrCreate();
    expect(key, hasLength(44));
    expect(await stored(), key);
  });

  test('only Android looks for an old key', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    mockLegacyKey(() => 'old');

    expect(await DatabaseKey.getOrCreate(), isNot('old'));
    expect(legacyReads, 0);
  });
}
