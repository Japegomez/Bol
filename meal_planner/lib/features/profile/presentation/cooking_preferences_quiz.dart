import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_planner/core/locale/l10n_extension.dart';
import 'package:meal_planner/core/locale/localized_data.dart';
import 'package:meal_planner/features/profile/domain/cooking_preferences.dart';
import 'package:meal_planner/features/profile/presentation/cooking_preferences_onboarding_provider.dart';
import 'package:meal_planner/features/profile/presentation/profile_provider.dart';
import 'package:meal_planner/features/profile/presentation/widgets/cooking_preferences_editors.dart';

/// First-run questionnaire shown after the spotlight onboarding tour.
class CookingPreferencesQuiz extends ConsumerStatefulWidget {
  const CookingPreferencesQuiz({super.key});

  @override
  ConsumerState<CookingPreferencesQuiz> createState() =>
      _CookingPreferencesQuizState();
}

class _CookingPreferencesQuizState
    extends ConsumerState<CookingPreferencesQuiz> {
  static const _stepCount = 4;

  int _step = 0;
  Set<String> _allergens = {};
  CookingPreferences _preferences = const CookingPreferences();
  bool _initialized = false;
  bool _isSaving = false;
  String? _errorMessage;

  Future<void> _persist({required bool markComplete}) async {
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      final preferred = normalizePreferredOilKey(_preferences.preferredOil);
      final frying = normalizeFryingOilKey(_preferences.fryingOil);
      final prefs = _preferences.copyWith(
        preferredOil: preferred,
        fryingOil: frying,
      );

      // Dismiss the quiz immediately so profile reloads cannot remount it.
      if (markComplete) {
        await ref
            .read(cookingPreferencesOnboardingCompletedProvider.notifier)
            .complete();
      }

      await ref
          .read(profileProvider.notifier)
          .saveCookingPreferencesQuiz(
            allergens: normalizeAllergenKeys(_allergens),
            preferences: prefs,
            markOnboardingComplete: markComplete,
          );
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.toString());
      }
      rethrow;
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _skip() async {
    try {
      await _persist(markComplete: true);
    } catch (_) {
      // Error already surfaced.
    }
  }

  Future<void> _next() async {
    if (_step < _stepCount - 1) {
      setState(() => _step += 1);
      return;
    }
    try {
      await _persist(markComplete: true);
    } catch (_) {
      // Error already surfaced.
    }
  }

  String _stepTitle() {
    final l10n = context.l10n;
    return switch (_step) {
      0 => l10n.cookingPreferencesStepAllergies,
      1 => l10n.cookingPreferencesStepOils,
      2 => l10n.cookingPreferencesStepDiet,
      _ => l10n.cookingPreferencesStepExtras,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final profile = ref.watch(profileProvider).valueOrNull;
    if (!_initialized && profile != null) {
      _allergens = {...normalizeAllergenKeys(profile.allergens)};
      _preferences = profile.cookingPreferences;
      _initialized = true;
    }

    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: colorScheme.scrim.withValues(alpha: 0.55),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520, maxHeight: 720),
            child: Card(
              margin: const EdgeInsets.all(16),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${_step + 1}/$_stepCount',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _stepTitle(),
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.cookingPreferencesSubtitle,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(value: (_step + 1) / _stepCount),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _errorMessage!,
                        style: TextStyle(color: colorScheme.error),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Expanded(
                      child: SingleChildScrollView(
                        child: switch (_step) {
                          0 => AllergiesPreferencesEditor(
                            allergens: _allergens,
                            enabled: !_isSaving,
                            onChanged: (value) =>
                                setState(() => _allergens = value),
                          ),
                          1 => OilPreferencesEditor(
                            preferences: _preferences,
                            enabled: !_isSaving,
                            onChanged: (value) =>
                                setState(() => _preferences = value),
                          ),
                          2 => DietPreferencesEditor(
                            preferences: _preferences,
                            enabled: !_isSaving,
                            onChanged: (value) =>
                                setState(() => _preferences = value),
                          ),
                          _ => ExtrasPreferencesEditor(
                            preferences: _preferences,
                            enabled: !_isSaving,
                            onChanged: (value) =>
                                setState(() => _preferences = value),
                          ),
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        TextButton(
                          onPressed: _isSaving ? null : _skip,
                          child: Text(l10n.cookingPreferencesQuizSkip),
                        ),
                        const Spacer(),
                        if (_step > 0)
                          IconButton(
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).backButtonTooltip,
                            onPressed: _isSaving
                                ? null
                                : () => setState(() => _step -= 1),
                            icon: const Icon(Icons.arrow_back),
                          ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: _isSaving ? null : _next,
                          child: _isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  _step == _stepCount - 1
                                      ? l10n.cookingPreferencesQuizFinish
                                      : l10n.cookingPreferencesQuizNext,
                                ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
