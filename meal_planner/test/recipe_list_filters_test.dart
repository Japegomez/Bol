import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/supabase/models/recipe.dart';
import 'package:meal_planner/features/recipes/presentation/list_title_translation_provider.dart';
import 'package:meal_planner/features/recipes/presentation/recipe_list_screen.dart';
import 'package:meal_planner/features/recipes/presentation/recipe_provider.dart';
import 'package:meal_planner/features/social/domain/public_recipe_summary.dart';
import 'package:meal_planner/features/social/presentation/explore_screen.dart';
import 'package:meal_planner/features/social/presentation/feed_screen.dart';
import 'package:meal_planner/features/social/presentation/social_provider.dart';
import 'package:meal_planner/l10n/app_localizations.dart';

final _date = DateTime(2026);

List<PublicRecipeSummary> _publicRecipes(int count) => [
  for (var i = 0; i < count; i++)
    PublicRecipeSummary(
      id: '$i',
      userId: 'u',
      title: 'Receta $i',
      servings: 2,
      tags: const [],
      createdAt: _date,
      authorName: 'Ana',
      avgScore: 0,
      ratingCount: 0,
    ),
];

List<Recipe> _ownRecipes(int count) => [
  for (var i = 0; i < count; i++)
    Recipe(
      id: '$i',
      userId: 'u',
      title: 'Receta $i',
      servings: 2,
      tags: const [],
      isPublic: false,
      createdAt: _date,
      updatedAt: _date,
    ),
];

int _reloads = 0;

class _FakeExplore extends ExploreRecipesNotifier {
  _FakeExplore(this.count);
  final int count;

  @override
  ExploreRecipesState build() =>
      ExploreRecipesState(recipes: _publicRecipes(count), hasMore: false);

  @override
  Future<void> reload() async => _reloads++;
}

class _FakeFeed extends FeedNotifier {
  @override
  FeedState build() => FeedState(recipes: _publicRecipes(1), hasMore: false);

  @override
  Future<void> reload() async => _reloads++;
}

class _FakeFavorites extends RecipeFavoritesNotifier {
  @override
  Future<Set<String>> build() async => {};
}

void main() {
  const platforms = TargetPlatformVariant({
    TargetPlatform.android,
    TargetPlatform.iOS,
  });

  setUp(() => _reloads = 0);

  Future<ProviderContainer> pumpScreen(
    WidgetTester tester,
    Widget screen, {
    int count = 20,
  }) async {
    final container = ProviderContainer(
      overrides: [
        publicTagsProvider.overrideWith((ref) async => {'quick'}),
        exploreRecipesProvider.overrideWith(() => _FakeExplore(count)),
        feedProvider.overrideWith(_FakeFeed.new),
        recipeListProvider.overrideWith((ref) async {
          _reloads++;
          return _ownRecipes(count);
        }),
        recipeTagsProvider.overrideWith(
          (ref) async => {'budget', 'quick', 'batch_cooking'},
        ),
        recipeFavoritesProvider.overrideWith(_FakeFavorites.new),
        listTitleTranslationsProvider.overrideWith((ref, _) async => {}),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('es'),
          home: screen,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  final filters = {
    'Explore': (
      const ExploreScreen(),
      ['Seleccionar región', 'Seleccionar categoría'],
    ),
    'Recipes': (
      const RecipeListScreen(),
      ['Favoritos', 'Seleccionar categoría'],
    ),
  };
  for (final MapEntry(key: name, value: (screen, labels)) in filters.entries) {
    testWidgets('$name filters scroll away and the search bar stays', (
      tester,
    ) async {
      await pumpScreen(tester, screen);
      final header = [
        for (final label in labels) find.text(label).hitTestable(),
        find.textContaining('Ordenado por').hitTestable(),
      ];
      for (final item in header) {
        expect(item, findsOneWidget);
      }

      final list = find.byType(CustomScrollView);
      await tester.drag(list, const Offset(0, -400));
      await tester.pumpAndSettle();
      for (final item in header) {
        expect(item, findsNothing);
      }
      expect(find.byType(SearchBar).hitTestable(), findsOneWidget);

      await tester.drag(list, const Offset(0, 400));
      await tester.pumpAndSettle();
      for (final item in header) {
        expect(item, findsOneWidget);
      }
    });
  }

  testWidgets('Recipes picks categories from a sheet instead of chips', (
    tester,
  ) async {
    final container = await pumpScreen(tester, const RecipeListScreen());
    expect(find.text('económica'), findsNothing);

    await tester.tap(find.text('Seleccionar categoría'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('económica'));
    await tester.tap(find.text('Aplicar'));
    await tester.pumpAndSettle();
    expect(container.read(recipeListFilterProvider).tags, {'budget'});
    expect(find.text('económica'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('recipes-category-filter')),
        matching: find.byIcon(Icons.clear),
      ),
    );
    await tester.pumpAndSettle();
    expect(container.read(recipeListFilterProvider).tags, isEmpty);
    expect(find.text('Seleccionar categoría'), findsOneWidget);
  });

  for (final (name, screen) in [
    ('Explore', const ExploreScreen()),
    ('Feed', const FeedScreen()),
    ('Recipes', const RecipeListScreen()),
  ]) {
    testWidgets('$name can be refreshed when the recipes fit on screen', (
      tester,
    ) async {
      await pumpScreen(tester, screen, count: 1);
      final before = _reloads;
      await tester.drag(find.byType(Card), const Offset(0, 350));
      await tester.pumpAndSettle();
      expect(_reloads, before + 1);
    }, variant: platforms);
  }
}
