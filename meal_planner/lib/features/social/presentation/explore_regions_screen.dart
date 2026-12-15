import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:meal_planner/core/locale/l10n_extension.dart';
import 'package:meal_planner/core/widgets/pull_to_refresh.dart';
import 'package:meal_planner/features/recipes/data/recipe_translation_repository.dart';
import 'package:meal_planner/features/recipes/presentation/list_title_translation_provider.dart';
import 'package:meal_planner/features/regions/domain/region_recipe_counts.dart';
import 'package:meal_planner/features/regions/domain/region_selection.dart';
import 'package:meal_planner/features/regions/domain/spain_regions.dart';
import 'package:meal_planner/features/regions/presentation/spain_region_map.dart';
import 'package:meal_planner/features/social/presentation/social_provider.dart';
import 'package:meal_planner/features/social/presentation/widgets/public_recipe_card.dart';

/// Explore screen for browsing public recipes by Spanish autonomous community
/// and province. Recipes are listed below the map once a community is picked.
class ExploreRegionsScreen extends ConsumerStatefulWidget {
  const ExploreRegionsScreen({super.key});

  @override
  ConsumerState<ExploreRegionsScreen> createState() =>
      _ExploreRegionsScreenState();
}

class _ExploreRegionsScreenState extends ConsumerState<ExploreRegionsScreen> {
  final _scrollController = ScrollController();

  /// Community whose province map is currently shown (null = Spain map).
  String? _focusedCommunity;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    // Read-only during initState — writing providers here throws.
    final draft = ref.read(exploreRegionSelectionProvider);
    final applied = ref.read(exploreFilterProvider).regions;
    final initial = draft.isEmpty ? applied : draft;
    _focusedCommunity = initial.multiProvinceCommunities.firstOrNull?.code;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncDraftFromAppliedFilter();
      ref.invalidate(publicRecipeOriginCountsProvider);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// Align the in-progress draft with the Explore filter after the first frame.
  void _syncDraftFromAppliedFilter() {
    final applied = ref.read(exploreFilterProvider).regions;
    if (ref.read(exploreRegionSelectionProvider) == applied) return;
    ref.read(exploreRegionSelectionProvider.notifier).state = applied;
    setState(() {
      _focusedCommunity = applied.multiProvinceCommunities.firstOrNull?.code;
    });
  }

  void _onScroll() {
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      ref.read(regionRecipesProvider.notifier).loadMore();
    }
  }

  void _update(RegionSelection Function(RegionSelection) change) {
    final notifier = ref.read(exploreRegionSelectionProvider.notifier);
    notifier.state = change(notifier.state);
  }

  void _toggleProvince(String code) {
    _update((s) => s.toggleProvince(code));
  }

  void _selectCommunity(String code) {
    final community = spainCommunityByCode(code);
    final wasSelected = ref
        .read(exploreRegionSelectionProvider)
        .communities
        .contains(code);
    _update((s) => s.toggleCommunity(code));
    setState(() {
      if (community != null && !community.isSingleProvince && !wasSelected) {
        _focusedCommunity = code;
      } else if (wasSelected && _focusedCommunity == code) {
        _focusedCommunity = null;
      }
    });
  }

  void _backToSpain() {
    setState(() => _focusedCommunity = null);
  }

  void _applyFilterAndOpenExplore() {
    final selection = ref.read(exploreRegionSelectionProvider);
    if (selection.isEmpty) return;
    final current = ref.read(exploreFilterProvider);
    ref.read(exploreFilterProvider.notifier).state = current.copyWith(
      regions: selection,
    );
    context.go('/home/explore');
  }

  Future<void> _refresh() async {
    await Future.wait([
      ref.refresh(publicRecipeOriginCountsProvider.future),
      ref.read(regionRecipesProvider.notifier).reload(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final counts =
        ref.watch(publicRecipeOriginCountsProvider).valueOrNull ??
        const RegionRecipeCounts();
    final selection = ref.watch(exploreRegionSelectionProvider);
    final focused = spainCommunityByCode(_focusedCommunity);
    final viewingProvinces =
        focused != null &&
        !focused.isSingleProvince &&
        selection.communities.contains(focused.code);
    final mapMaxHeight = (MediaQuery.sizeOf(context).height * 0.50).clamp(
      360.0,
      580.0,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.exploreRegionsTitle),
        actions: [
          TextButton(
            onPressed: selection.isEmpty ? null : _applyFilterAndOpenExplore,
            child: Text(l10n.exploreRegionsAddFilter),
          ),
        ],
      ),
      body: PullToRefresh(
        onRefresh: _refresh,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              sliver: SliverList.list(
                children: [
                  if (viewingProvinces)
                    Row(
                      children: [
                        TextButton.icon(
                          onPressed: _backToSpain,
                          icon: const Icon(Icons.arrow_back, size: 18),
                          label: Text(l10n.exploreRegionsBackToSpain),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            focused.name,
                            style: theme.textTheme.titleSmall,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '${counts.byCommunity[focused.code] ?? 0}',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    )
                  else
                    Text(
                      l10n.exploreRegionsCount(counts.total),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  const SizedBox(height: 8),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: viewingProvinces
                        ? SpainCommunityProvinceMap(
                            key: ValueKey('explore-prov-${focused.code}'),
                            communityCode: focused.code,
                            selectedProvinces: {
                              for (final p in focused.provinces)
                                if (selection.provinces.contains(p.code))
                                  p.code,
                            },
                            counts: counts.provinceCountsFor(focused),
                            maxHeight: mapMaxHeight,
                            onProvinceTap: _toggleProvince,
                          )
                        : SpainRegionMap(
                            key: const ValueKey('explore-spain'),
                            counts: counts.byCommunity,
                            selectedCommunities: selection.communities,
                            maxHeight: mapMaxHeight,
                            onCommunityTap: _selectCommunity,
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      viewingProvinces
                          ? l10n.exploreRegionsTapProvinceHint
                          : l10n.exploreRegionsTapHint,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _CommunityDropdown(
                    key: const ValueKey('explore-regions-communities'),
                    selection: selection,
                    counts: counts,
                    onToggle: _selectCommunity,
                  ),
                  if (selection.multiProvinceCommunities.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _ProvinceDropdown(
                      key: const ValueKey('explore-regions-provinces'),
                      selection: selection,
                      counts: counts,
                      onToggle: _toggleProvince,
                    ),
                  ],
                  const SizedBox(height: 16),
                ],
              ),
            ),
            if (!selection.isEmpty) const _RegionRecipesSliver(),
          ],
        ),
      ),
    );
  }
}

class _RegionRecipesSliver extends ConsumerWidget {
  const _RegionRecipesSliver();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(regionRecipesProvider);
    const padding = EdgeInsets.fromLTRB(16, 0, 16, 24);

    if (state.isLoading && state.recipes.isEmpty) {
      return SliverPadding(
        padding: padding,
        sliver: SliverList.builder(
          itemCount: 3,
          itemBuilder: (_, _) => const PublicRecipeCardSkeleton(),
        ),
      );
    }

    if (state.error != null && state.recipes.isEmpty) {
      return SliverPadding(
        padding: padding,
        sliver: SliverToBoxAdapter(
          child: Column(
            children: [
              Text(l10n.errorWithMessage(state.error!)),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () =>
                    ref.read(regionRecipesProvider.notifier).reload(),
                child: Text(l10n.retry),
              ),
            ],
          ),
        ),
      );
    }

    if (state.recipes.isEmpty) {
      return SliverPadding(
        padding: padding,
        sliver: SliverToBoxAdapter(
          child: Text(
            l10n.exploreRegionsNoRecipes,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      );
    }

    final titles =
        ref
            .watch(
              listTitleTranslationsProvider(
                TitleTranslationRequest(
                  targetLang: ref.watch(currentLanguageCodeProvider),
                  ids: state.recipes.map((r) => r.id),
                ),
              ),
            )
            .valueOrNull ??
        const <String, String>{};

    return SliverPadding(
      padding: padding,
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
    );
  }
}

class _CommunityDropdown extends StatelessWidget {
  const _CommunityDropdown({
    super.key,
    required this.selection,
    required this.counts,
    required this.onToggle,
  });

  final RegionSelection selection;
  final RegionRecipeCounts counts;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final names = [
      for (final c in spainCommunities)
        if (selection.communities.contains(c.code)) c.name,
    ];
    return _MultiSelectDropdown(
      label: l10n.exploreRegionsCommunitiesLabel,
      summary: names.isEmpty
          ? l10n.exploreRegionsPickCommunities
          : names.join(', '),
      hasSelection: names.isNotEmpty,
      items: [
        for (final community in spainCommunities)
          _MultiSelectItem(
            label: community.name,
            count: counts.byCommunity[community.code] ?? 0,
            selected: selection.communities.contains(community.code),
            onToggle: () => onToggle(community.code),
          ),
      ],
    );
  }
}

class _ProvinceDropdown extends StatelessWidget {
  const _ProvinceDropdown({
    super.key,
    required this.selection,
    required this.counts,
    required this.onToggle,
  });

  final RegionSelection selection;
  final RegionRecipeCounts counts;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final communities = selection.multiProvinceCommunities;
    final names = [
      for (final c in communities)
        for (final p in c.provinces)
          if (selection.provinces.contains(p.code)) p.name,
    ];
    return _MultiSelectDropdown(
      label: l10n.exploreRegionsProvincesLabel,
      summary: names.isEmpty
          ? l10n.exploreRegionsAllProvinces
          : names.join(', '),
      hasSelection: names.isNotEmpty,
      items: [
        for (final community in communities) ...[
          if (communities.length > 1) _MenuHeader(community.name),
          for (final province in community.provinces)
            _MultiSelectItem(
              label: province.name,
              count: counts.byProvince[province.code] ?? 0,
              selected: selection.provinces.contains(province.code),
              onToggle: () => onToggle(province.code),
            ),
        ],
      ],
    );
  }
}

/// Field-like button that opens a menu of checkboxes and stays open while
/// the user ticks several entries.
class _MultiSelectDropdown extends StatelessWidget {
  const _MultiSelectDropdown({
    required this.label,
    required this.summary,
    required this.hasSelection,
    required this.items,
  });

  final String label;
  final String summary;
  final bool hasSelection;
  final List<Widget> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => MenuAnchor(
        style: MenuStyle(
          minimumSize: WidgetStatePropertyAll(Size(constraints.maxWidth, 0)),
          maximumSize: WidgetStatePropertyAll(Size(constraints.maxWidth, 360)),
        ),
        menuChildren: items,
        builder: (context, controller, _) => InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: () =>
              controller.isOpen ? controller.close() : controller.open(),
          child: InputDecorator(
            isFocused: controller.isOpen,
            decoration: InputDecoration(
              labelText: label,
              border: const OutlineInputBorder(),
              isDense: true,
              suffixIcon: Icon(
                controller.isOpen ? Icons.arrow_drop_up : Icons.arrow_drop_down,
              ),
            ),
            child: Text(
              summary,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: hasSelection ? null : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MultiSelectItem extends StatelessWidget {
  const _MultiSelectItem({
    required this.label,
    required this.count,
    required this.selected,
    required this.onToggle,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasRecipes = count > 0;
    return CheckboxMenuButton(
      value: selected,
      closeOnActivate: false,
      onChanged: (_) => onToggle(),
      // Keeps the count badge clear of the menu scrollbar.
      style: MenuItemButton.styleFrom(
        padding: const EdgeInsetsDirectional.only(start: 12, end: 28),
      ),
      trailingIcon: Container(
        constraints: const BoxConstraints(minWidth: 28),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: hasRecipes
              ? theme.colorScheme.secondaryContainer
              : theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          '$count',
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(
            color: hasRecipes
                ? theme.colorScheme.onSecondaryContainer
                : theme.colorScheme.onSurfaceVariant,
            fontWeight: hasRecipes ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(end: 16),
        child: Text(label),
      ),
    );
  }
}

class _MenuHeader extends StatelessWidget {
  const _MenuHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        text,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}
