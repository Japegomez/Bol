import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:meal_planner/core/locale/l10n_extension.dart';
import 'package:meal_planner/core/offline/can_edit_offline_provider.dart';
import 'package:meal_planner/core/review/review_prompt_service.dart';
import 'package:meal_planner/core/review/weekly_review_prompt.dart';
import 'package:meal_planner/core/widgets/connectivity_banner.dart';
import 'package:meal_planner/features/cooking/presentation/cooking_screen.dart';
import 'package:meal_planner/features/cooking/presentation/cooking_session_provider.dart';
import 'package:meal_planner/features/cooking/presentation/widgets/cooking_banner.dart';
import 'package:meal_planner/features/onboarding/presentation/onboarding_overlay.dart';
import 'package:meal_planner/features/onboarding/presentation/onboarding_provider.dart';
import 'package:meal_planner/features/profile/presentation/cooking_preferences_onboarding_provider.dart';
import 'package:meal_planner/features/profile/presentation/cooking_preferences_quiz.dart';
import 'package:meal_planner/features/shopping/presentation/shopping_provider.dart';
import 'package:meal_planner/features/social/presentation/social_provider.dart';

class HomeShell extends ConsumerWidget {
  const HomeShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  void _onTap(
    int index,
    WidgetRef ref,
    BuildContext context, {
    required bool onboardingActive,
  }) {
    if (onboardingActive) return;

    final isOffline = ref.read(isOfflineProvider);
    if (index == 0 && isOffline) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.exploreUnavailableOffline)),
      );
      return;
    }

    if (index != navigationShell.currentIndex) {
      ReviewPromptService.recordNavChange();
    }

    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );

    if (index == 0) {
      // Region map counts may have changed while editing recipes elsewhere.
      ref.invalidate(publicRecipeOriginCountsProvider);
    }
    if (index == 3) {
      ref.read(shoppingItemsProvider.notifier).reload();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOffline = ref.watch(isOfflineProvider);
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final navDisabledColor = theme.colorScheme.onSurface.withValues(
      alpha: 0.38,
    );

    final onboardingPending = ref.watch(onboardingCompletedProvider) == false;
    final preferencesPending =
        !onboardingPending &&
        ref.watch(cookingPreferencesOnboardingCompletedProvider) == false;
    final cookingSession = ref.watch(cookingSessionProvider);
    final blockNav = preferencesPending || onboardingPending;

    Color? navIconColor(int index) {
      if (index == 0 && isOffline) return navDisabledColor;
      return null;
    }

    final navigationBar = NavigationBar(
      selectedIndex: navigationShell.currentIndex,
      onDestinationSelected: (index) =>
          _onTap(index, ref, context, onboardingActive: blockNav),
      destinations: [
        NavigationDestination(
          icon: Icon(Icons.explore_outlined, color: navIconColor(0)),
          selectedIcon: Icon(Icons.explore, color: navIconColor(0)),
          label: l10n.navExplore,
        ),
        NavigationDestination(
          icon: Icon(Icons.menu_book_outlined, color: navIconColor(1)),
          selectedIcon: Icon(Icons.menu_book, color: navIconColor(1)),
          label: l10n.navRecipeBook,
        ),
        NavigationDestination(
          icon: Icon(Icons.calendar_month_outlined, color: navIconColor(2)),
          selectedIcon: Icon(Icons.calendar_month, color: navIconColor(2)),
          label: l10n.navPlanner,
        ),
        NavigationDestination(
          icon: Icon(Icons.shopping_cart_outlined, color: navIconColor(3)),
          selectedIcon: Icon(Icons.shopping_cart, color: navIconColor(3)),
          label: l10n.navShopping,
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline, color: navIconColor(4)),
          selectedIcon: Icon(Icons.person, color: navIconColor(4)),
          label: l10n.navProfile,
        ),
      ],
    );

    return WeeklyReviewPrompt(
      child: Stack(
        children: [
          Scaffold(
            body: OfflineBannerBody(child: navigationShell),
            bottomNavigationBar: IgnorePointer(
              ignoring: blockNav,
              child: cookingSession != null && !cookingSession.isExpanded
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CookingBanner(session: cookingSession),
                        navigationBar,
                      ],
                    )
                  : navigationBar,
            ),
          ),
          if (cookingSession != null && cookingSession.isExpanded && !blockNav)
            CookingScreen(session: cookingSession),
          if (onboardingPending)
            OnboardingOverlay(navigationShell: navigationShell),
          if (preferencesPending) const CookingPreferencesQuiz(),
        ],
      ),
    );
  }
}
