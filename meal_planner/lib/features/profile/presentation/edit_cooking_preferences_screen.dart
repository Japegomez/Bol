import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:meal_planner/core/locale/l10n_extension.dart';
import 'package:meal_planner/core/widgets/app_button.dart';
import 'package:meal_planner/features/profile/domain/cooking_preferences.dart';
import 'package:meal_planner/features/profile/presentation/profile_provider.dart';
import 'package:meal_planner/features/profile/presentation/widgets/cooking_preferences_editors.dart';

class EditCookingPreferencesScreen extends ConsumerStatefulWidget {
  const EditCookingPreferencesScreen({super.key});

  @override
  ConsumerState<EditCookingPreferencesScreen> createState() =>
      _EditCookingPreferencesScreenState();
}

class _EditCookingPreferencesScreenState
    extends ConsumerState<EditCookingPreferencesScreen> {
  CookingPreferences _preferences = const CookingPreferences();
  bool _initialized = false;
  bool _isSaving = false;
  String? _errorMessage;

  Future<void> _save() async {
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      final preferred = normalizePreferredOilKey(_preferences.preferredOil);
      final frying = normalizeFryingOilKey(_preferences.fryingOil);
      if (isOtherOilKey(preferred) && otherOilSubstance(preferred) == null) {
        setState(() => _errorMessage = context.l10n.oilOtherInvalid);
        return;
      }
      if (isOtherOilKey(frying) && otherOilSubstance(frying) == null) {
        setState(() => _errorMessage = context.l10n.oilOtherInvalid);
        return;
      }

      await ref
          .read(profileProvider.notifier)
          .updateCookingPreferences(
            _preferences.copyWith(preferredOil: preferred, fryingOil: frying),
          );
      if (!mounted) return;
      final profileError = ref.read(profileProvider).error;
      if (profileError != null) {
        setState(() => _errorMessage = profileError.toString());
        return;
      }
      context.pop();
    } catch (e) {
      if (mounted) setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final profileAsync = ref.watch(profileProvider);
    final profile = profileAsync.valueOrNull;

    if (!_initialized && profile != null) {
      _preferences = profile.cookingPreferences;
      _initialized = true;
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.cookingPreferencesTitle)),
      body: profileAsync.hasError && !_initialized
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l10n.errorWithMessage(profileAsync.error.toString())),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => ref.invalidate(profileProvider),
                      child: Text(l10n.retry),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  l10n.cookingPreferencesSubtitle,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                OilPreferencesEditor(
                  preferences: _preferences,
                  enabled: !_isSaving,
                  onChanged: (prefs) => setState(() => _preferences = prefs),
                ),
                const Divider(height: 32),
                Text(
                  l10n.dietPatternLabel,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                DietPreferencesEditor(
                  preferences: _preferences,
                  enabled: !_isSaving,
                  onChanged: (prefs) => setState(() => _preferences = prefs),
                ),
                const Divider(height: 32),
                ExtrasPreferencesEditor(
                  preferences: _preferences,
                  enabled: !_isSaving,
                  onChanged: (prefs) => setState(() => _preferences = prefs),
                ),
                const SizedBox(height: 24),
                AppButton(
                  label: l10n.save,
                  isLoading: _isSaving,
                  onPressed: _isSaving ? null : _save,
                ),
              ],
            ),
    );
  }
}
