import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/recipes/domain/default_cooking_glossary.dart';

void main() {
  group('defaultCookingGlossaryByLocale', () {
    test('provides expanded, duplicate-free entries for every locale', () {
      for (final entry in defaultCookingGlossaryByLocale.entries) {
        final locale = entry.key;
        final items = entry.value;
        expect(items.length, greaterThanOrEqualTo(80), reason: locale);

        final seen = <String>{};
        for (final item in items) {
          expect(item.term.trim(), isNotEmpty, reason: locale);
          expect(item.definition.trim(), isNotEmpty, reason: locale);
          final normalized = item.term.trim().toLowerCase();
          expect(
            seen.add(normalized),
            isTrue,
            reason: 'Duplicate glossary term "$normalized" in $locale',
          );
        }
      }
    });

    test('includes culinary concepts beyond cooking actions', () {
      final esTerms = defaultGlossaryForLocale('es').map((e) => e.term).toSet();
      expect(
        esTerms,
        containsAll([
          'Reacción de Maillard',
          'Umami',
          'Mise en place',
          'Punto de humo',
          'Roux',
          'Gluten',
          'Batch cooking',
          'Contaminación cruzada',
          'Calor residual',
        ]),
      );

      final enTerms = defaultGlossaryForLocale('en').map((e) => e.term).toSet();
      expect(
        enTerms,
        containsAll([
          'Maillard reaction',
          'Umami',
          'Mise en place',
          'Smoke point',
          'Roux',
          'Gluten',
          'Batch cooking',
          'Cross-contamination',
          'Carryover cooking',
        ]),
      );

      final itTerms = defaultGlossaryForLocale('it').map((e) => e.term).toSet();
      expect(
        itTerms,
        containsAll([
          'Reazione di Maillard',
          'Umami',
          'Mise en place',
          'Punto di fumo',
          'Roux',
          'Glutine',
          'Batch cooking',
          'Contaminazione crociata',
          'Calore residuo',
        ]),
      );
    });
  });
}
