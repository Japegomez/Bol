import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_planner/features/auth/domain/auth_state.dart';
import 'package:meal_planner/features/auth/presentation/auth_provider.dart';
import 'package:meal_planner/features/profile/presentation/profile_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _storageKeyFor(String userId) =>
    'app.cooking_preferences_onboarding_completed.$userId';

String? _userIdFromAuth(AsyncValue<AuthState> authAsync) {
  return switch (authAsync.valueOrNull) {
    AuthAuthenticated(user: final user) => user.id,
    _ => null,
  };
}

/// `null` = loading / unknown, `false` = quiz pending, `true` = completed.
///
/// Mirrors the spotlight-tour flag so the quiz stays dismissed even if the
/// profile round-trip fails to echo `preferences_onboarding_completed_at`.
final cookingPreferencesOnboardingCompletedProvider =
    NotifierProvider<CookingPreferencesOnboardingCompletedNotifier, bool?>(
      CookingPreferencesOnboardingCompletedNotifier.new,
    );

class CookingPreferencesOnboardingCompletedNotifier extends Notifier<bool?> {
  String? _activeUserId;

  @override
  bool? build() {
    final initialUserId = _userIdFromAuth(ref.read(authStateProvider));
    _activeUserId = initialUserId;

    ref.listen<AsyncValue<AuthState>>(authStateProvider, (previous, next) {
      _syncForAuth(next);
    });

    ref.listen(profileProvider, (previous, next) {
      final profile = next.valueOrNull;
      if (profile == null) return;
      _syncFromProfile(
        profile.cookingPreferences.preferencesOnboardingCompleted,
      );
    });

    if (initialUserId != null) {
      Future.microtask(() => _restore(initialUserId));
    }

    return null;
  }

  void _syncForAuth(AsyncValue<AuthState> authAsync) {
    final userId = _userIdFromAuth(authAsync);

    if (userId == _activeUserId) return;
    _activeUserId = userId;

    if (userId == null) {
      state = null;
      return;
    }

    Future.microtask(() => _restore(userId));
  }

  void _syncFromProfile(bool completedOnServer) {
    final userId = _activeUserId;
    if (userId == null) return;

    if (completedOnServer) {
      if (state == true) return;
      state = true;
      Future.microtask(() async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_storageKeyFor(userId), true);
      });
      return;
    }

    // Profile resolved as incomplete: show quiz unless already dismissed locally.
    if (state != true) {
      state = false;
    }
  }

  Future<void> _restore(String userId) async {
    if (_activeUserId != userId) return;

    final prefs = await SharedPreferences.getInstance();
    final local = prefs.getBool(_storageKeyFor(userId));
    if (local != null) {
      if (_activeUserId != userId) return;
      state = local;
      return;
    }

    final profileCompleted =
        ref
            .read(profileProvider)
            .valueOrNull
            ?.cookingPreferences
            .preferencesOnboardingCompleted ==
        true;
    if (_activeUserId != userId) return;
    if (profileCompleted) {
      state = true;
      await prefs.setBool(_storageKeyFor(userId), true);
      return;
    }

    // Keep null until the profile resolves so existing users (server flag set,
    // local key missing) do not flash the quiz while loading.
    if (ref.read(profileProvider).hasValue) {
      state = false;
    }
  }

  Future<void> complete() async {
    final authState = ref.read(authStateProvider).valueOrNull;
    if (authState is! AuthAuthenticated) return;

    final userId = authState.user.id;
    state = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_storageKeyFor(userId), true);
  }
}
