import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/profile/domain/cooking_preferences.dart';

void main() {
  group('CookingPreferences', () {
    test('defaults and resolved frying oil', () {
      const prefs = CookingPreferences();
      expect(prefs.preferredOil, CookingOilKeys.evoo);
      expect(prefs.fryingOil, CookingOilKeys.sameAsDefault);
      expect(prefs.resolvedFryingOil, CookingOilKeys.evoo);
      expect(prefs.dietPattern, DietPatternKeys.omnivore);
      expect(prefs.spiceLevel, SpiceLevelKeys.mild);
      expect(prefs.defaultServings, 4);
      expect(prefs.preferencesOnboardingCompleted, isFalse);
    });

    test('toAssistantJson resolves same_as_default frying oil', () {
      const prefs = CookingPreferences(
        preferredOil: CookingOilKeys.coconut,
        fryingOil: CookingOilKeys.sameAsDefault,
      );
      expect(prefs.toAssistantJson()['fryingOil'], CookingOilKeys.coconut);
    });

    test('fromJson normalizes invalid values', () {
      final prefs = CookingPreferences.fromJson({
        'preferredOil': 'not-an-oil',
        'fryingOil': 'nope',
        'dietPattern': 'carnivore',
        'dislikedIngredients': [' Cilantro ', 'cilantro', '', 'a' * 50],
        'spiceLevel': 'nuclear',
        'defaultServings': 99,
        'preferencesOnboardingCompletedAt': '2024-01-02T03:04:05.000Z',
      });
      expect(prefs.preferredOil, CookingOilKeys.evoo);
      expect(prefs.fryingOil, CookingOilKeys.sameAsDefault);
      expect(prefs.dietPattern, DietPatternKeys.omnivore);
      expect(prefs.dislikedIngredients, ['cilantro']);
      expect(prefs.spiceLevel, SpiceLevelKeys.mild);
      expect(prefs.defaultServings, 4);
      expect(prefs.preferencesOnboardingCompleted, isTrue);
    });

    test('encodeOtherOil and encodeDislikedIngredient', () {
      expect(encodeOtherOil('  Sesame Oil '), 'other:sesame oil');
      expect(encodeOtherOil('!!!'), isNull);
      expect(encodeDislikedIngredient('  Cilantro '), 'cilantro');
      expect(encodeDislikedIngredient(''), isNull);
    });

    test('toDbUpdate optionally marks onboarding complete', () {
      const prefs = CookingPreferences(
        preferredOil: CookingOilKeys.olive,
        dietPattern: DietPatternKeys.vegetarian,
      );
      final without = prefs.toDbUpdate(markOnboardingComplete: false);
      expect(
        without.containsKey('preferences_onboarding_completed_at'),
        isFalse,
      );
      expect(without['preferred_oil'], 'olive');

      final withFlag = prefs.toDbUpdate(markOnboardingComplete: true);
      expect(withFlag['preferences_onboarding_completed_at'], isA<String>());
    });
  });
}
