import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_planner/features/regions/domain/region_recipe_counts.dart';
import 'package:meal_planner/features/regions/domain/region_selection.dart';
import 'package:meal_planner/features/social/data/social_repository.dart';
import 'package:meal_planner/features/social/domain/public_recipe_detail.dart';
import 'package:meal_planner/features/social/domain/public_recipe_summary.dart';

final socialRepositoryProvider = Provider<SocialRepository>((ref) {
  return SocialRepository();
});

class ExploreFilter {
  const ExploreFilter({
    this.search = '',
    this.tags = const {},
    this.sort = 'recent',
    this.regions = const RegionSelection(),
  });

  final String search;
  final Set<String> tags;
  final String sort;

  /// Region filter applied from the Explore regions screen.
  final RegionSelection regions;

  ExploreFilter copyWith({
    String? search,
    Set<String>? tags,
    bool clearTags = false,
    String? sort,
    RegionSelection? regions,
    bool clearRegions = false,
  }) {
    return ExploreFilter(
      search: search ?? this.search,
      tags: clearTags ? {} : (tags ?? this.tags),
      sort: sort ?? this.sort,
      regions: clearRegions
          ? const RegionSelection()
          : (regions ?? this.regions),
    );
  }
}

final publicRecipeOriginCountsProvider = FutureProvider<RegionRecipeCounts>((
  ref,
) {
  return ref.watch(socialRepositoryProvider).fetchPublicOriginCounts();
});

final exploreFilterProvider = StateProvider<ExploreFilter>(
  (ref) => const ExploreFilter(),
);

final feedTagsFilterProvider = StateProvider<Set<String>>((ref) => {});

final publicTagsProvider = FutureProvider<Set<String>>((ref) async {
  return ref.watch(socialRepositoryProvider).fetchPublicTags();
});

class ExploreRecipesState {
  const ExploreRecipesState({
    this.recipes = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.page = 0,
    this.error,
  });

  final List<PublicRecipeSummary> recipes;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final int page;
  final String? error;

  ExploreRecipesState copyWith({
    List<PublicRecipeSummary>? recipes,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    int? page,
    String? error,
    bool clearError = false,
  }) {
    return ExploreRecipesState(
      recipes: recipes ?? this.recipes,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      page: page ?? this.page,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class ExploreRecipesNotifier extends Notifier<ExploreRecipesState> {
  SocialRepository get _repo => ref.read(socialRepositoryProvider);

  @override
  ExploreRecipesState build() {
    ref.listen(exploreFilterProvider, (_, _) => reload());
    Future.microtask(reload);
    return const ExploreRecipesState(isLoading: true);
  }

  Future<void> reload() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final filter = ref.read(exploreFilterProvider);
      final recipes = await _repo.fetchPublicRecipes(
        search: filter.search,
        tags: filter.tags,
        sort: filter.sort,
        communities: filter.regions.queryCommunities,
        provinces: filter.regions.queryProvinces,
        page: 0,
      );
      state = ExploreRecipesState(
        recipes: recipes,
        hasMore: recipes.length >= SocialRepository.pageSize,
        page: 0,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> loadMore() async {
    // Filters scroll with the list, so this can run before the first page.
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;
    if (state.recipes.isEmpty) return;
    state = state.copyWith(isLoadingMore: true, clearError: true);
    try {
      final filter = ref.read(exploreFilterProvider);
      final nextPage = state.page + 1;
      final recipes = await _repo.fetchPublicRecipes(
        search: filter.search,
        tags: filter.tags,
        sort: filter.sort,
        communities: filter.regions.queryCommunities,
        provinces: filter.regions.queryProvinces,
        page: nextPage,
      );
      state = state.copyWith(
        recipes: [...state.recipes, ...recipes],
        page: nextPage,
        hasMore: recipes.length >= SocialRepository.pageSize,
        isLoadingMore: false,
      );
    } catch (e) {
      state = state.copyWith(isLoadingMore: false, error: e.toString());
    }
  }
}

final exploreRecipesProvider =
    NotifierProvider<ExploreRecipesNotifier, ExploreRecipesState>(
      ExploreRecipesNotifier.new,
    );

final exploreRegionSelectionProvider = StateProvider<RegionSelection>(
  (ref) => const RegionSelection(),
);

/// Public recipes from the regions picked on the Explore regions screen.
/// Stays empty until at least one community is selected.
class RegionRecipesNotifier extends Notifier<ExploreRecipesState> {
  SocialRepository get _repo => ref.read(socialRepositoryProvider);
  int _requestGeneration = 0;

  @override
  ExploreRecipesState build() {
    ref.listen(exploreRegionSelectionProvider, (_, _) => reload());
    if (ref.read(exploreRegionSelectionProvider).isEmpty) {
      return const ExploreRecipesState(hasMore: false);
    }
    Future.microtask(reload);
    return const ExploreRecipesState(isLoading: true);
  }

  Future<void> reload() async {
    final generation = ++_requestGeneration;
    final selection = ref.read(exploreRegionSelectionProvider);
    if (selection.isEmpty) {
      state = const ExploreRecipesState(hasMore: false);
      return;
    }
    state = state.copyWith(
      isLoading: true,
      isLoadingMore: false,
      clearError: true,
    );
    try {
      final recipes = await _repo.fetchPublicRecipes(
        communities: selection.queryCommunities,
        provinces: selection.queryProvinces,
        page: 0,
      );
      if (generation != _requestGeneration) return;
      state = ExploreRecipesState(
        recipes: recipes,
        hasMore: recipes.length >= SocialRepository.pageSize,
        page: 0,
      );
    } catch (e) {
      if (generation != _requestGeneration) return;
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;
    final generation = _requestGeneration;
    final selection = ref.read(exploreRegionSelectionProvider);
    state = state.copyWith(isLoadingMore: true, clearError: true);
    try {
      final nextPage = state.page + 1;
      final recipes = await _repo.fetchPublicRecipes(
        communities: selection.queryCommunities,
        provinces: selection.queryProvinces,
        page: nextPage,
      );
      if (generation != _requestGeneration) return;
      state = state.copyWith(
        recipes: [...state.recipes, ...recipes],
        page: nextPage,
        hasMore: recipes.length >= SocialRepository.pageSize,
        isLoadingMore: false,
      );
    } catch (e) {
      if (generation != _requestGeneration) return;
      state = state.copyWith(isLoadingMore: false, error: e.toString());
    }
  }
}

final regionRecipesProvider =
    NotifierProvider<RegionRecipesNotifier, ExploreRecipesState>(
      RegionRecipesNotifier.new,
    );

final publicRecipeDetailProvider =
    FutureProvider.family<PublicRecipeDetail, String>((ref, recipeId) async {
      return ref
          .watch(socialRepositoryProvider)
          .fetchPublicRecipeDetail(recipeId);
    });

final socialPhotoUrlProvider = FutureProvider.family<String?, String?>((
  ref,
  photoPath,
) async {
  if (photoPath == null) return null;
  return ref.watch(socialRepositoryProvider).resolvePhotoUrl(photoPath);
});

class FeedState {
  const FeedState({
    this.recipes = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.page = 0,
    this.error,
  });

  final List<PublicRecipeSummary> recipes;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final int page;
  final String? error;

  FeedState copyWith({
    List<PublicRecipeSummary>? recipes,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    int? page,
    String? error,
    bool clearError = false,
  }) {
    return FeedState(
      recipes: recipes ?? this.recipes,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      page: page ?? this.page,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class FeedNotifier extends Notifier<FeedState> {
  SocialRepository get _repo => ref.read(socialRepositoryProvider);
  int _requestGeneration = 0;

  @override
  FeedState build() {
    ref.listen(feedTagsFilterProvider, (_, _) => reload());
    Future.microtask(reload);
    return const FeedState(isLoading: true);
  }

  Future<void> reload() async {
    final generation = ++_requestGeneration;
    state = state.copyWith(
      isLoading: true,
      isLoadingMore: false,
      clearError: true,
    );
    try {
      final tags = ref.read(feedTagsFilterProvider);
      final recipes = await _repo.fetchFeed(page: 0, tags: tags);
      if (generation != _requestGeneration) return;
      state = FeedState(
        recipes: recipes,
        hasMore: recipes.length >= SocialRepository.pageSize,
        page: 0,
      );
    } catch (e) {
      if (generation != _requestGeneration) return;
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore) return;
    final generation = _requestGeneration;
    state = state.copyWith(isLoadingMore: true, clearError: true);
    try {
      final nextPage = state.page + 1;
      final tags = ref.read(feedTagsFilterProvider);
      final recipes = await _repo.fetchFeed(page: nextPage, tags: tags);
      if (generation != _requestGeneration) return;
      state = state.copyWith(
        recipes: [...state.recipes, ...recipes],
        page: nextPage,
        hasMore: recipes.length >= SocialRepository.pageSize,
        isLoadingMore: false,
      );
    } catch (e) {
      if (generation != _requestGeneration) return;
      state = state.copyWith(isLoadingMore: false, error: e.toString());
    }
  }
}

final feedProvider = NotifierProvider<FeedNotifier, FeedState>(
  FeedNotifier.new,
);

final publicProfileProvider = FutureProvider.family<PublicProfileData, String>((
  ref,
  userId,
) async {
  return ref.watch(socialRepositoryProvider).fetchPublicProfile(userId);
});

final isFollowingProvider = FutureProvider.family<bool, String>((
  ref,
  userId,
) async {
  return ref.watch(socialRepositoryProvider).isFollowing(userId);
});
