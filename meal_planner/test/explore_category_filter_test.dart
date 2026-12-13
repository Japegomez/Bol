import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/social/presentation/explore_screen.dart';
import 'package:meal_planner/features/social/presentation/social_provider.dart';
import 'package:meal_planner/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'ExploreScreen hides category chips until Select category is tapped and applies selections',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          publicTagsProvider.overrideWith(
            (ref) async => {'batch_cooking', 'budget', 'quick'},
          ),
          exploreRecipesProvider.overrideWith(_FakeExploreRecipesNotifier.new),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('es'),
            home: ExploreScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Category chips must not be shown upfront; only the selector options.
      expect(find.text('Seleccionar región'), findsOneWidget);
      expect(find.text('Seleccionar categoría'), findsOneWidget);
      expect(find.text('batch cooking'), findsNothing);
      expect(find.text('económica'), findsNothing);

      // Open the category picker sheet.
      await tester.tap(find.text('Seleccionar categoría'));
      await tester.pumpAndSettle();

      expect(find.text('batch cooking'), findsOneWidget);
      expect(find.text('económica'), findsOneWidget);
      expect(find.text('rápida'), findsOneWidget);

      await tester.tap(find.text('batch cooking'));
      await tester.tap(find.text('económica'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('explore-categories-apply')));
      await tester.pumpAndSettle();

      expect(container.read(exploreFilterProvider).tags, {
        'batch_cooking',
        'budget',
      });
      expect(find.text('batch cooking, económica'), findsOneWidget);

      // Deleting the active category chip clears the tag filter.
      final categoryChip = find.byKey(
        const ValueKey('explore-category-filter'),
      );
      await tester.tap(
        find.descendant(of: categoryChip, matching: find.byIcon(Icons.clear)),
      );
      await tester.pumpAndSettle();

      expect(container.read(exploreFilterProvider).tags, isEmpty);
      expect(find.text('Seleccionar categoría'), findsOneWidget);
    },
  );
}

class _FakeExploreRecipesNotifier extends ExploreRecipesNotifier {
  @override
  ExploreRecipesState build() {
    ref.watch(exploreFilterProvider);
    return const ExploreRecipesState(hasMore: false);
  }

  @override
  Future<void> reload() async {}

  @override
  Future<void> loadMore() async {}
}
