import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/recipes/presentation/widgets/recipe_categories_dropdown.dart';
import 'package:meal_planner/features/recipes/presentation/widgets/recipe_metadata_summary.dart';
import 'package:meal_planner/l10n/app_localizations.dart';

void main() {
  group('RecipeMetadataSummary', () {
    testWidgets(
      'centers public chip vertically with servings and prep time, and places cook time directly below prep time',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('es'),
            home: Scaffold(
              body: Padding(
                padding: EdgeInsets.all(16),
                child: RecipeMetadataSummary(
                  servingsLabel: '2 raciones',
                  publicBadgeLabel: 'Pública',
                  prepTimeLabel: 'Prep: 15 min',
                  cookTimeLabel: 'Cocción: 50 min',
                ),
              ),
            ),
          ),
        );

        final servingsRect = tester.getRect(
          find.byKey(const ValueKey('recipe-meta-servings')),
        );
        final publicRect = tester.getRect(
          find.byKey(const ValueKey('recipe-meta-public-chip')),
        );
        final prepRect = tester.getRect(
          find.byKey(const ValueKey('recipe-meta-prep-time')),
        );
        final cookRect = tester.getRect(
          find.byKey(const ValueKey('recipe-meta-cook-time')),
        );

        expect(publicRect.center.dy, closeTo(servingsRect.center.dy, 1.5));
        expect(publicRect.center.dy, closeTo(prepRect.center.dy, 1.5));
        expect(cookRect.left, closeTo(prepRect.left, 0.5));
        expect(cookRect.top, greaterThan(prepRect.bottom));

        final publicLabel = tester.getRect(find.text('Pública'));
        expect(publicRect.width, greaterThanOrEqualTo(publicLabel.width));
        expect(publicRect.height, greaterThanOrEqualTo(publicLabel.height));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('places cook time on top row when prep time is absent', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('es'),
          home: Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: RecipeMetadataSummary(
                servingsLabel: '4 raciones',
                publicBadgeLabel: 'Pública',
                cookTimeLabel: 'Cocción: 30 min',
              ),
            ),
          ),
        ),
      );

      final publicRect = tester.getRect(
        find.byKey(const ValueKey('recipe-meta-public-chip')),
      );
      final cookRect = tester.getRect(
        find.byKey(const ValueKey('recipe-meta-cook-time')),
      );

      expect(cookRect.center.dy, closeTo(publicRect.center.dy, 1.5));
    });
  });

  group('RecipeCategoriesDropdown', () {
    testWidgets('hides category chips until expanded', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('es'),
          home: Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: RecipeCategoriesDropdown(
                tags: ['main_course', 'egg_free', 'nut_free'],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Categorías'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('plato principal'), findsNothing);
      expect(find.text('sin huevo'), findsNothing);

      await tester.tap(find.text('Categorías'));
      await tester.pumpAndSettle();

      expect(find.text('plato principal'), findsOneWidget);
      expect(find.text('sin huevo'), findsOneWidget);
      expect(find.text('sin frutos secos'), findsOneWidget);
    });
  });
}
