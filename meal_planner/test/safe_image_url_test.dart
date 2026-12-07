import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/utils/safe_image_url.dart';

void main() {
  group('looksLikeAbsoluteUrl', () {
    test('detects any scheme', () {
      expect(looksLikeAbsoluteUrl('https://evil.example/x.png'), isTrue);
      expect(looksLikeAbsoluteUrl('http://evil.example/x.png'), isTrue);
      expect(looksLikeAbsoluteUrl('javascript:alert(1)'), isTrue);
      expect(looksLikeAbsoluteUrl('data:image/png;base64,AAAA'), isTrue);
    });

    test('storage-relative paths are not absolute', () {
      expect(looksLikeAbsoluteUrl('user-id/recipe-id/photo.jpg'), isFalse);
      expect(looksLikeAbsoluteUrl('user-id/avatar.jpg'), isFalse);
    });
  });

  group('allowedExternalAvatarUrl', () {
    test('allows https googleusercontent hosts', () {
      const url = 'https://lh3.googleusercontent.com/a/abc=s96-c';
      expect(allowedExternalAvatarUrl(url), url);
    });

    test('rejects other hosts, schemes and look-alikes', () {
      expect(allowedExternalAvatarUrl('https://evil.example/a.png'), isNull);
      expect(
        allowedExternalAvatarUrl('http://lh3.googleusercontent.com/a'),
        isNull,
      );
      expect(
        allowedExternalAvatarUrl('https://googleusercontent.com.evil.io/a'),
        isNull,
      );
      expect(
        allowedExternalAvatarUrl('https://evil.io/?x=.googleusercontent.com'),
        isNull,
      );
      expect(allowedExternalAvatarUrl('not a url'), isNull);
    });
  });
}
