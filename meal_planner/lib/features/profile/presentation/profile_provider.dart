import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:meal_planner/core/locale/localized_data.dart';
import 'package:meal_planner/core/supabase/models/profile.dart';
import 'package:meal_planner/features/auth/domain/auth_state.dart';
import 'package:meal_planner/features/auth/presentation/auth_provider.dart';
import 'package:meal_planner/features/profile/data/profile_repository.dart';
import 'package:meal_planner/features/profile/domain/cooking_preferences.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository();
});

final profileProvider = AsyncNotifierProvider<ProfileNotifier, Profile?>(
  ProfileNotifier.new,
);

class ProfileNotifier extends AsyncNotifier<Profile?> {
  ProfileRepository get _repository => ref.read(profileRepositoryProvider);

  String? get _userId {
    final authState = ref.read(authStateProvider).valueOrNull;
    if (authState is AuthAuthenticated) return authState.user.id;
    return null;
  }

  @override
  Future<Profile?> build() async {
    ref.watch(authStateProvider);
    final userId = _userId;
    if (userId == null) return null;
    return _repository.fetchProfile(userId);
  }

  Future<void> updateUsername(String username) async {
    final userId = _userId;
    if (userId == null) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await _repository.updateProfile(userId: userId, username: username);
      return _repository.fetchProfile(userId);
    });
  }

  Future<void> updateAvatar(XFile file) async {
    final userId = _userId;
    if (userId == null) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final path = await _repository.uploadAvatar(userId, file);
      await _repository.updateProfile(userId: userId, avatarPath: path);
      return _repository.fetchProfile(userId);
    });
  }

  Future<void> removeAvatar() async {
    final userId = _userId;
    if (userId == null) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await _repository.deleteAvatar(userId);
      return _repository.fetchProfile(userId);
    });
  }

  Future<void> updateAllergens(List<String> allergens) async {
    final userId = _userId;
    if (userId == null) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await _repository.updateAllergens(
        userId: userId,
        allergens: normalizeAllergenKeys(allergens),
      );
      return _repository.fetchProfile(userId);
    });
  }

  Future<void> updateCookingPreferences(
    CookingPreferences preferences, {
    bool markOnboardingComplete = false,
  }) async {
    final userId = _userId;
    if (userId == null) return;

    final previous = state.valueOrNull;
    try {
      await _repository.updateCookingPreferences(
        userId: userId,
        preferences: preferences,
        markOnboardingComplete: markOnboardingComplete,
      );
      final merged = await _fetchAfterCookingPreferencesSave(
        userId: userId,
        preferences: preferences,
        markOnboardingComplete: markOnboardingComplete,
        previous: previous,
      );
      state = AsyncData(merged);
    } catch (error, stackTrace) {
      state = previous != null
          ? AsyncData(previous)
          : AsyncError(error, stackTrace);
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  /// Saves allergens + cooking prefs without an intermediate profile reload
  /// that would remount the first-run quiz mid-save.
  Future<void> saveCookingPreferencesQuiz({
    required List<String> allergens,
    required CookingPreferences preferences,
    required bool markOnboardingComplete,
  }) async {
    final userId = _userId;
    if (userId == null) return;

    final previous = state.valueOrNull;
    final normalizedAllergens = normalizeAllergenKeys(allergens);
    try {
      await _repository.updateAllergens(
        userId: userId,
        allergens: normalizedAllergens,
      );
      await _repository.updateCookingPreferences(
        userId: userId,
        preferences: preferences,
        markOnboardingComplete: markOnboardingComplete,
      );
      final merged = await _fetchAfterCookingPreferencesSave(
        userId: userId,
        preferences: preferences,
        markOnboardingComplete: markOnboardingComplete,
        allergens: normalizedAllergens,
        previous: previous,
      );
      state = AsyncData(merged);
    } catch (error, stackTrace) {
      state = previous != null
          ? AsyncData(previous)
          : AsyncError(error, stackTrace);
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  Future<Profile?> _fetchAfterCookingPreferencesSave({
    required String userId,
    required CookingPreferences preferences,
    required bool markOnboardingComplete,
    List<String>? allergens,
    Profile? previous,
  }) async {
    final completedAt = markOnboardingComplete
        ? (preferences.preferencesOnboardingCompletedAt ??
              DateTime.now().toUtc())
        : preferences.preferencesOnboardingCompletedAt ??
              previous?.cookingPreferences.preferencesOnboardingCompletedAt;

    final savedPreferences = preferences.copyWith(
      preferencesOnboardingCompletedAt: completedAt,
    );

    try {
      final fetched = await _repository.fetchProfile(userId);
      if (fetched == null) {
        return previous?.copyWith(
          allergens: allergens ?? previous.allergens,
          cookingPreferences: savedPreferences,
        );
      }
      // Prefer the just-saved values so a stale/default RPC payload cannot
      // wipe the editor after a successful update.
      return fetched.copyWith(
        allergens: allergens ?? fetched.allergens,
        cookingPreferences: savedPreferences.copyWith(
          preferencesOnboardingCompletedAt:
              fetched.cookingPreferences.preferencesOnboardingCompletedAt ??
              savedPreferences.preferencesOnboardingCompletedAt,
        ),
      );
    } catch (_) {
      if (previous == null) rethrow;
      return previous.copyWith(
        allergens: allergens ?? previous.allergens,
        cookingPreferences: savedPreferences,
      );
    }
  }

  Future<void> refresh() async {
    final userId = _userId;
    if (userId == null) {
      state = const AsyncData(null);
      return;
    }

    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repository.fetchProfile(userId));
  }
}
