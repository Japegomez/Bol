import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:meal_planner/core/locale/l10n_extension.dart';
import 'package:meal_planner/core/widgets/filter_option_button.dart';
import 'package:meal_planner/core/widgets/pull_to_refresh.dart';
import 'package:meal_planner/features/onboarding/presentation/onboarding_targets.dart';
import 'package:meal_planner/features/recipes/data/recipe_translation_repository.dart';
import 'package:meal_planner/features/recipes/presentation/list_title_translation_provider.dart';
import 'package:meal_planner/features/recipes/presentation/widgets/category_picker_sheet.dart';
import 'package:meal_planner/features/regions/domain/region_selection.dart';
import 'package:meal_planner/features/social/presentation/social_provider.dart';
import 'package:meal_planner/features/social/presentation/widgets/public_recipe_card.dart';
import 'package:meal_planner/features/social/presentation/widgets/social_sort_label.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;
    if (currentScroll >= maxScroll - 200) {
      ref.read(exploreRecipesProvider.notifier).loadMore();
    }
  }

  Future<void> _reload() {
    ref.invalidate(publicRecipeOriginCountsProvider);
    return ref.read(exploreRecipesProvider.notifier).reload();
  }

  void _openRegions() {
    ref.read(exploreRegionSelectionProvider.notifier).state = ref
        .read(exploreFilterProvider)
        .regions;
    ref.invalidate(publicRecipeOriginCountsProvider);
    context.push('/home/explore/regions');
  }

  Future<void> _openCategories() async {
    final current = ref.read(exploreFilterProvider);
    final selected = await showCategoryPickerSheet(
      context,
      tagsProvider: publicTagsProvider,
      initialTags: current.tags,
    );
    if (selected == null || !mounted) return;
    ref.read(exploreFilterProvider.notifier).state = ref
        .read(exploreFilterProvider)
        .copyWith(tags: selected);
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      ref.read(exploreFilterProvider.notifier).state = ref
          .read(exploreFilterProvider)
          .copyWith(search: value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final exploreState = ref.watch(exploreRecipesProvider);
    final filter = ref.watch(exploreFilterProvider);
    final l10n = context.l10n;
    final sortLabel = filter.sort == 'top' ? l10n.topRated : l10n.mostRecent;
    final regionLabel = filter.regions.isEmpty
        ? null
        : filter.regions.displayLabel;
    final categoryLabel = categoryFilterLabel(l10n, filter.tags);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.exploreTitle),
        actions: [
          IconButton(
            key: OnboardingTargets.keyFor(OnboardingTarget.exploreFeedButton),
            icon: const Icon(Icons.rss_feed_outlined),
            tooltip: context.l10n.feedTooltip,
            onPressed: () => context.push('/home/explore/feed'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: SearchBar(
              constraints: const BoxConstraints(
                minWidth: double.infinity,
                minHeight: 56,
              ),
              controller: _searchController,
              hintText: context.l10n.searchPublicRecipes,
              leading: const Icon(Icons.search),
              onChanged: _onSearchChanged,
              trailing: _searchController.text.isNotEmpty
                  ? [
                      IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _onSearchChanged('');
                        },
                      ),
                    ]
                  : null,
            ),
          ),
          Expanded(
            child: PullToRefresh(
              onRefresh: _reload,
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                FilterOptionButton(
                                  key: const ValueKey('explore-region-filter'),
                                  icon: Icons.map_outlined,
                                  selectedIcon: Icons.place,
                                  placeholderLabel:
                                      l10n.exploreRegionsFilterChip,
                                  selectedLabel: regionLabel,
                                  onPressed: _openRegions,
                                  onCleared: () {
                                    ref
                                        .read(exploreFilterProvider.notifier)
                                        .state = filter.copyWith(
                                      clearRegions: true,
                                    );
                                    ref
                                            .read(
                                              exploreRegionSelectionProvider
                                                  .notifier,
                                            )
                                            .state =
                                        const RegionSelection();
                                  },
                                ),
                                FilterOptionButton(
                                  key: const ValueKey(
                                    'explore-category-filter',
                                  ),
                                  icon: Icons.sell_outlined,
                                  selectedIcon: Icons.sell,
                                  placeholderLabel:
                                      l10n.exploreCategoriesFilterChip,
                                  selectedLabel: categoryLabel,
                                  onPressed: _openCategories,
                                  onCleared: () {
                                    ref
                                        .read(exploreFilterProvider.notifier)
                                        .state = filter.copyWith(
                                      clearTags: true,
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                        SocialSortLabel<String>(
                          label: sortLabel,
                          value: filter.sort,
                          options: [
                            SocialSortOption(
                              value: 'recent',
                              label: l10n.mostRecent,
                            ),
                            SocialSortOption(
                              value: 'top',
                              label: l10n.topRated,
                            ),
                          ],
                          onSelected: (sort) {
                            ref.read(exploreFilterProvider.notifier).state =
                                filter.copyWith(sort: sort);
                          },
                        ),
                      ],
                    ),
                  ),
                  _buildResults(context, exploreState),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Sliver with the recipes, or with the loading, error or empty state.
  Widget _buildResults(BuildContext context, ExploreRecipesState state) {
    if (state.isLoading && state.recipes.isEmpty) {
      return const PublicRecipeCardSkeletonSliver();
    }

    if (state.error != null && state.recipes.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(context.l10n.errorWithMessage(state.error!)),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () =>
                    ref.read(exploreRecipesProvider.notifier).reload(),
                child: Text(context.l10n.retry),
              ),
            ],
          ),
        ),
      );
    }

    if (state.recipes.isEmpty) {
      return SliverPadding(
        padding: const EdgeInsets.all(16),
        sliver: SliverList.list(
          children: [
            const SizedBox(height: 48),
            Icon(
              Icons.explore_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(context.l10n.noPublicRecipesYet, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              context.l10n.publishToExploreHint,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    final targetLang = ref.watch(currentLanguageCodeProvider);
    final titles =
        ref
            .watch(
              listTitleTranslationsProvider(
                TitleTranslationRequest(
                  targetLang: targetLang,
                  ids: state.recipes.map((r) => r.id),
                ),
              ),
            )
            .valueOrNull ??
        const <String, String>{};

    return PublicRecipeListPhotoGate(
      recipes: state.recipes,
      placeholder: const PublicRecipeCardSkeletonSliver(),
      child: SliverPadding(
        padding: const EdgeInsets.all(16),
        sliver: SliverList.builder(
          itemCount: state.recipes.length + (state.isLoadingMore ? 1 : 0),
          itemBuilder: (context, index) {
            if (index >= state.recipes.length) {
              return const PublicRecipeCardSkeleton();
            }
            final recipe = state.recipes[index];
            return PublicRecipeCard(
              recipe: recipe,
              titleOverride: titles[recipe.id],
            );
          },
        ),
      ),
    );
  }
}
