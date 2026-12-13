import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/sync/recipe_form_data_codec.dart';
import 'package:meal_planner/features/recipes/data/recipe_assistant_repository.dart';
import 'package:meal_planner/features/recipes/domain/recipe_form_data.dart';
import 'package:meal_planner/features/regions/domain/region_recipe_counts.dart';
import 'package:meal_planner/features/regions/domain/region_selection.dart';
import 'package:meal_planner/features/regions/domain/spain_map_shapes.dart';
import 'package:meal_planner/features/regions/domain/spain_province_map_shapes.dart';
import 'package:meal_planner/features/regions/domain/spain_regions.dart';
import 'package:meal_planner/features/regions/presentation/spain_region_map.dart';
import 'package:meal_planner/features/social/domain/public_recipe_summary.dart';
import 'package:meal_planner/features/social/presentation/explore_regions_screen.dart';
import 'package:meal_planner/features/social/presentation/social_provider.dart';
import 'package:meal_planner/l10n/app_localizations.dart';

Offset _anchor(String code) {
  final anchor = spainCommunityAnchors[code]!;
  return Offset(anchor[0], anchor[1]);
}

void main() {
  group('Spain region catalog', () {
    test('has 19 communities and 52 provinces with unique codes', () {
      expect(spainCommunities, hasLength(19));
      final communityCodes = spainCommunities.map((c) => c.code).toSet();
      expect(communityCodes, hasLength(19));

      final provinceCodes = [
        for (final community in spainCommunities)
          for (final province in community.provinces) province.code,
      ];
      expect(provinceCodes, hasLength(52));
      expect(provinceCodes.toSet(), hasLength(52));
    });

    test('every community has map geometry and a label anchor', () {
      final codes = spainCommunities.map((c) => c.code).toSet();
      expect(spainCommunityShapes.keys.toSet(), codes);
      expect(spainCommunityAnchors.keys.toSet(), codes);
    });

    test('every multi-province community has complete province map data', () {
      final multi = spainCommunities.where((c) => !c.isSingleProvince).toList();
      expect(spainCommunityProvinceMaps.keys.toSet(), {
        for (final c in multi) c.code,
      });

      for (final community in multi) {
        final map = spainCommunityProvinceMaps[community.code]!;
        final expectedProvs = {for (final p in community.provinces) p.code};
        expect(
          map.shapes.keys.toSet(),
          expectedProvs,
          reason: '${community.code} shapes',
        );
        expect(
          map.anchors.keys.toSet(),
          expectedProvs,
          reason: '${community.code} anchors',
        );
        for (final p in community.provinces) {
          final a = map.anchors[p.code]!;
          expect(
            spainProvinceAt(community.code, Offset(a[0], a[1])),
            p.code,
            reason: '${community.code}/${p.code}',
          );
        }
      }
    });

    test('matches the CHECK constraints of the 054 migration', () {
      final sql = File(
        '../supabase/migrations/054_recipe_origin.sql',
      ).readAsStringSync();
      final pairs = RegExp(
        r"\('([A-Z]{2})', '([A-Z]{1,2})'\)",
      ).allMatches(sql).map((m) => '${m[1]}-${m[2]}').toSet();
      final expected = {
        for (final community in spainCommunities)
          for (final province in community.provinces)
            '${community.code}-${province.code}',
      };
      expect(pairs, expected);
    });
  });

  group('RecipeOrigin.fromCodes', () {
    test('returns null for missing or unknown communities', () {
      expect(RecipeOrigin.fromCodes(null, null), isNull);
      expect(RecipeOrigin.fromCodes('XX', 'SE'), isNull);
    });

    test('keeps a province that belongs to the community', () {
      final origin = RecipeOrigin.fromCodes('AN', 'J')!;
      expect(origin.provinceCode, 'J');
      expect(origin.displayName, 'Jaén, Andalucía');
      expect(origin.shortName, 'Jaén');
    });

    test('drops a province from another community', () {
      final origin = RecipeOrigin.fromCodes('AN', 'M')!;
      expect(origin.provinceCode, isNull);
      expect(origin.displayName, 'Andalucía');
    });

    test('fills the province of single-province communities', () {
      final origin = RecipeOrigin.fromCodes('AS', null)!;
      expect(origin.provinceCode, 'O');
      expect(origin.displayName, 'Asturias');
    });

    test('normalises optional locality and formats display/short names', () {
      final withProvince = RecipeOrigin.fromCodes(
        'CL',
        'SA',
        locality: '  La Alberca  ',
      )!;
      expect(withProvince.locality, 'La Alberca');
      expect(
        withProvince.displayName,
        'La Alberca · Salamanca, Castilla y León',
      );
      expect(withProvince.shortName, 'La Alberca');

      final singleProvince = RecipeOrigin.fromCodes(
        'CB',
        null,
        locality: 'Valles Pasiegos',
      )!;
      expect(singleProvince.displayName, 'Valles Pasiegos · Cantabria');

      final blankLocality = RecipeOrigin.fromCodes('AN', 'J', locality: '   ')!;
      expect(blankLocality.locality, isNull);
    });
  });

  group('spainCommunityAt', () {
    test('finds communities at their anchors', () {
      for (final code in ['MD', 'AN', 'GA', 'CT', 'CL', 'PV', 'CE', 'ML']) {
        expect(spainCommunityAt(_anchor(code)), code, reason: code);
      }
    });

    test('returns null in the sea', () {
      expect(spainCommunityAt(const Offset(990, 690)), isNull);
    });
  });

  testWidgets('tapping the map reports the community', (tester) async {
    String? tapped;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SizedBox(
            width: spainMapWidth / 2,
            child: SpainRegionMap(
              counts: const {'MD': 3},
              onCommunityTap: (code) => tapped = code,
            ),
          ),
        ),
      ),
    );

    final mapTopLeft = tester.getTopLeft(
      find.descendant(
        of: find.byType(InteractiveViewer),
        matching: find.byType(CustomPaint),
      ),
    );
    await tester.tapAt(mapTopLeft + _anchor('AN') / 2);
    expect(tapped, 'AN');
  });

  testWidgets('tapping a province map reports the province', (tester) async {
    String? tapped;
    const width = 500.0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SizedBox(
            width: width,
            child: SpainCommunityProvinceMap(
              communityCode: 'AN',
              counts: const {'J': 3, 'SE': 1},
              onProvinceTap: (code) => tapped = code,
            ),
          ),
        ),
      ),
    );

    final box = tester.getRect(
      find.descendant(
        of: find.byType(InteractiveViewer),
        matching: find.byType(CustomPaint),
      ),
    );
    final data = spainCommunityProvinceMaps['AN']!;
    final scale = math.min(box.width / data.width, box.height / data.height);
    final dx = (box.width - data.width * scale) / 2;
    final dy = (box.height - data.height * scale) / 2;
    final anchor = data.anchors['J']!;
    await tester.tapAt(
      box.topLeft + Offset(dx + anchor[0] * scale, dy + anchor[1] * scale),
    );
    expect(tapped, 'J');
  });

  testWidgets('SpainRegionMap supports zoom in, zoom out, and reset', (
    tester,
  ) async {
    String? tapped;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        home: Scaffold(
          body: SizedBox(
            width: spainMapWidth / 2,
            child: SpainRegionMap(
              counts: const {'MD': 3},
              onCommunityTap: (code) => tapped = code,
            ),
          ),
        ),
      ),
    );

    final viewer = tester.widget<InteractiveViewer>(
      find.byType(InteractiveViewer),
    );
    final controller = viewer.transformationController!;
    expect(controller.value.getMaxScaleOnAxis(), closeTo(1.0, 0.001));
    expect(find.byKey(const ValueKey('map-zoom-reset')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('map-zoom-in')));
    await tester.pumpAndSettle();
    expect(controller.value.getMaxScaleOnAxis(), greaterThan(1.4));
    expect(find.byKey(const ValueKey('map-zoom-reset')), findsOneWidget);

    // Tapping center of the map while zoomed still resolves a community.
    final center = tester.getCenter(find.byType(InteractiveViewer));
    await tester.tapAt(center);
    expect(tapped, isNotNull);

    await tester.tap(find.byKey(const ValueKey('map-zoom-reset')));
    await tester.pumpAndSettle();
    expect(controller.value.getMaxScaleOnAxis(), closeTo(1.0, 0.001));
    expect(find.byKey(const ValueKey('map-zoom-reset')), findsNothing);
  });

  testWidgets('SpainCommunityProvinceMap supports zoom in, out, and reset', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: Locale('es'),
        home: Scaffold(
          body: SizedBox(
            width: 500,
            child: SpainCommunityProvinceMap(
              communityCode: 'AN',
              counts: {'J': 3, 'SE': 1},
            ),
          ),
        ),
      ),
    );

    final viewer = tester.widget<InteractiveViewer>(
      find.byType(InteractiveViewer),
    );
    final controller = viewer.transformationController!;
    expect(controller.value.getMaxScaleOnAxis(), closeTo(1.0, 0.001));

    await tester.tap(find.byKey(const ValueKey('map-zoom-in')));
    await tester.pumpAndSettle();
    final zoomedScale = controller.value.getMaxScaleOnAxis();
    expect(zoomedScale, greaterThan(1.4));

    await tester.tap(find.byKey(const ValueKey('map-zoom-out')));
    await tester.pumpAndSettle();
    expect(controller.value.getMaxScaleOnAxis(), closeTo(1.0, 0.001));
  });

  test('RegionRecipeCounts aggregates provinces into communities', () {
    final counts = RegionRecipeCounts.fromRows([
      {'origin_community': 'AN', 'origin_province': 'J', 'recipe_count': 2},
      {'origin_community': 'AN', 'origin_province': null, 'recipe_count': 1},
      {'origin_community': 'MD', 'origin_province': 'M', 'recipe_count': '4'},
      {'origin_community': null, 'origin_province': null, 'recipe_count': 9},
    ]);
    expect(counts.byCommunity, {'AN': 3, 'MD': 4});
    expect(counts.byProvince, {'J': 2, 'M': 4});
    expect(counts.total, 7);

    final andaluciaCounts = counts.provinceCountsFor(
      spainCommunityByCode('AN')!,
    );
    expect(andaluciaCounts['J'], 2);
    expect(andaluciaCounts['SE'], 0);
    expect(andaluciaCounts, hasLength(8));
  });

  test('RegionSelection narrows communities by their picked provinces', () {
    var selection = const RegionSelection()
        .toggleCommunity('AN')
        .toggleCommunity('MD')
        .toggleCommunity('CT');
    expect(selection.queryCommunities, {'AN', 'MD', 'CT'});
    expect(selection.multiProvinceCommunities.map((c) => c.code), ['AN', 'CT']);

    selection = selection.toggleProvince('J').toggleProvince('B');
    expect(selection.queryCommunities, {'MD'});
    expect(selection.queryProvinces, {'J', 'B'});

    selection = selection.toggleCommunity('AN');
    expect(selection.communities, {'MD', 'CT'});
    expect(selection.queryProvinces, {'B'});

    selection = selection.toggleProvince('B');
    expect(selection.queryCommunities, {'MD', 'CT'});
    expect(selection.queryProvinces, isEmpty);
  });

  test('PublicRecipeSummary parses origin columns including locality', () {
    final summary = PublicRecipeSummary.fromJson({
      'id': '1',
      'user_id': 'u',
      'title': 'Pipirrana',
      'servings': 4,
      'created_at': '2026-01-01T00:00:00Z',
      'origin_community': 'AN',
      'origin_province': 'J',
      'origin_locality': 'Úbeda',
    });
    expect(
      summary.origin,
      const RecipeOrigin(
        communityCode: 'AN',
        provinceCode: 'J',
        locality: 'Úbeda',
      ),
    );
  });

  test('offline codec round-trips the origin with locality', () {
    final form = RecipeFormData(
      title: 'Migas',
      ingredients: [IngredientFormItem(name: 'Pan')],
      steps: [StepFormItem(description: 'Remojar el pan')],
      origin: const RecipeOrigin(
        communityCode: 'EX',
        provinceCode: 'BA',
        locality: 'La Serena',
      ),
    );
    final decoded = RecipeFormDataCodec.fromJson(
      RecipeFormDataCodec.toJson(form),
    );
    expect(decoded.origin, form.origin);
  });

  test('transcribe flag is sent only for family recipe imports', () {
    expect(
      buildGenerateRecipeBody(
        const RecipeAssistantPromptInput(prompt: 'migas'),
      ),
      isNot(contains('transcribe')),
    );
    expect(
      buildGenerateRecipeBody(
        const RecipeAssistantPromptInput(prompt: 'nota', transcribe: true),
      )['transcribe'],
      isTrue,
    );
  });

  testWidgets(
    'ExploreRegionsScreen lists recipes only after picking communities',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          publicRecipeOriginCountsProvider.overrideWith(
            (ref) async => const RegionRecipeCounts(
              byCommunity: {'AN': 5, 'MD': 2},
              byProvince: {'J': 3, 'SE': 2, 'M': 2},
            ),
          ),
          regionRecipesProvider.overrideWith(_FakeRegionRecipesNotifier.new),
        ],
      );
      addTearDown(container.dispose);
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('es'),
            home: ExploreRegionsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Aún no hay recetas de aquí'), findsNothing);
      expect(
        find.byKey(const ValueKey('explore-regions-provinces')),
        findsNothing,
      );

      await tester.tap(
        find.byKey(const ValueKey('explore-regions-communities')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Andalucía'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Aragón'));
      await tester.pumpAndSettle();
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();

      expect(container.read(exploreRegionSelectionProvider).communities, {
        'AN',
        'AR',
      });
      expect(find.byType(SpainCommunityProvinceMap), findsOneWidget);
      expect(find.text('Aún no hay recetas de aquí'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('explore-regions-provinces')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jaén'));
      await tester.pumpAndSettle();

      final selection = container.read(exploreRegionSelectionProvider);
      expect(selection.queryCommunities, {'AR'});
      expect(selection.queryProvinces, {'J'});
      expect(find.text('Añadir filtro'), findsOneWidget);

      await tester.tap(find.text('España'));
      await tester.pumpAndSettle();
      expect(find.byType(SpainRegionMap), findsOneWidget);
    },
  );

  test('RegionSelection displayLabel prefers provinces when narrowed', () {
    final selection = const RegionSelection()
        .toggleCommunity('AN')
        .toggleCommunity('MD')
        .toggleProvince('J');
    expect(selection.displayLabel, 'Jaén, Comunidad de Madrid');
  });
}

class _FakeRegionRecipesNotifier extends RegionRecipesNotifier {
  @override
  ExploreRecipesState build() {
    ref.watch(exploreRegionSelectionProvider);
    return const ExploreRecipesState(hasMore: false);
  }
}
