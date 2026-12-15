import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/config/share_urls.dart';

void main() {
  group('ShareUrls.appLocationForIncomingUri', () {
    test('maps Supabase landing public recipe URL', () {
      final uri = Uri.parse(
        'https://hxtynisikjpwlvpdgdbt.supabase.co/functions/v1/share-landing/p/3101fa52-2927-4259-b9f1-9b206acc27bb',
      );
      expect(
        ShareUrls.appLocationForIncomingUri(uri),
        '/home/explore/recipe/3101fa52-2927-4259-b9f1-9b206acc27bb',
      );
    });

    test('maps Storage OG HTML public recipe URL', () {
      final uri = Uri.parse(
        'https://hxtynisikjpwlvpdgdbt.supabase.co/storage/v1/object/public/share-og/p/3101fa52-2927-4259-b9f1-9b206acc27bb.html',
      );
      expect(
        ShareUrls.appLocationForIncomingUri(uri),
        '/home/explore/recipe/3101fa52-2927-4259-b9f1-9b206acc27bb',
      );
    });

    test('maps Hosting public recipe URL', () {
      final uri = Uri.parse(
        'https://mealplanner-a818e.web.app/p/3101fa52-2927-4259-b9f1-9b206acc27bb',
      );
      expect(
        ShareUrls.appLocationForIncomingUri(uri),
        '/home/explore/recipe/3101fa52-2927-4259-b9f1-9b206acc27bb',
      );
    });

    test('maps Hosting private share URL', () {
      final uri = Uri.parse(
        'https://mealplanner-a818e.web.app/r/edaabb97dda745298bdb24c06b2fbf9abf71d8cbe9364f62b038774361470ab8',
      );
      expect(
        ShareUrls.appLocationForIncomingUri(uri),
        '/share/r/edaabb97dda745298bdb24c06b2fbf9abf71d8cbe9364f62b038774361470ab8',
      );
    });

    test('maps path-only public and private links', () {
      expect(
        ShareUrls.appLocationForIncomingUri(
          Uri.parse('/p/3101fa52-2927-4259-b9f1-9b206acc27bb'),
        ),
        '/home/explore/recipe/3101fa52-2927-4259-b9f1-9b206acc27bb',
      );
      expect(
        ShareUrls.appLocationForIncomingUri(Uri.parse('/r/abc123')),
        '/share/r/abc123',
      );
    });

    test('maps custom scheme', () {
      expect(
        ShareUrls.appLocationForIncomingUri(
          Uri.parse('bol://p/3101fa52-2927-4259-b9f1-9b206acc27bb'),
        ),
        '/home/explore/recipe/3101fa52-2927-4259-b9f1-9b206acc27bb',
      );
      expect(
        ShareUrls.appLocationForIncomingUri(Uri.parse('bol://r/tok')),
        '/share/r/tok',
      );
      expect(
        ShareUrls.appLocationForIncomingUri(Uri.parse('bol://h/ABC123')),
        '/home/profile/household/join?code=ABC123',
      );
    });

    test('maps household invite Hosting URL', () {
      final uri = Uri.parse('https://mealplanner-a818e.web.app/h/ABC123');
      expect(
        ShareUrls.appLocationForIncomingUri(uri),
        '/home/profile/household/join?code=ABC123',
      );
    });

    test('maps household invite path-only and storage OG URLs', () {
      expect(
        ShareUrls.appLocationForIncomingUri(Uri.parse('/h/ABC123')),
        '/home/profile/household/join?code=ABC123',
      );
      expect(
        ShareUrls.appLocationForIncomingUri(
          Uri.parse(
            'https://hxtynisikjpwlvpdgdbt.supabase.co/storage/v1/object/public/share-og/h/ABC123.html',
          ),
        ),
        '/home/profile/household/join?code=ABC123',
      );
      expect(
        ShareUrls.appLocationForIncomingUri(
          Uri.parse(
            'https://hxtynisikjpwlvpdgdbt.supabase.co/functions/v1/share-landing/h/ABC123',
          ),
        ),
        '/home/profile/household/join?code=ABC123',
      );
    });

    test('builds household invite link', () {
      expect(
        ShareUrls.householdInviteLink('ABC123'),
        'https://mealplanner-a818e.web.app/h/ABC123',
      );
    });

    test('builds private photo URL versioned by update time', () {
      expect(
        ShareUrls.privatePhotoUrl(
          'tok',
          version: DateTime.fromMillisecondsSinceEpoch(42),
        ),
        'https://hxtynisikjpwlvpdgdbt.supabase.co/functions/v1/share-landing/r/tok/image.jpg?v=42',
      );
    });

    test('ignores unrelated hosts and paths', () {
      expect(
        ShareUrls.appLocationForIncomingUri(
          Uri.parse('https://example.com/p/abc'),
        ),
        isNull,
      );
      expect(
        ShareUrls.appLocationForIncomingUri(Uri.parse('/home/explore/abc')),
        isNull,
      );
    });
  });
}
