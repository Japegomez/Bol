import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_planner/core/locale/l10n_extension.dart';
import 'package:meal_planner/core/locale/localized_data.dart';
import 'package:meal_planner/core/offline/can_edit_offline_provider.dart';
import 'package:meal_planner/features/profile/domain/cooking_preferences.dart';
import 'package:meal_planner/features/profile/presentation/profile_provider.dart';
import 'package:meal_planner/features/recipes/data/recipe_assistant_repository.dart';
import 'package:meal_planner/features/recipes/domain/recipe_form_data.dart';
import 'package:meal_planner/features/recipes/presentation/speech/recipe_speech_session.dart';
import 'package:meal_planner/features/recipes/presentation/widgets/recipe_assistant_prompt_sheet.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Opens a bottom sheet where the user can type or dictate an edit instruction
/// for the current [recipe]. Returns the updated [EditedRecipeResult] on
/// success, or `null` if dismissed.
Future<EditedRecipeResult?> showRecipeEditAssistantSheet(
  BuildContext context, {
  required RecipeFormData recipe,
}) {
  return showModalBottomSheet<EditedRecipeResult>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => _RecipeEditAssistantSheet(recipe: recipe),
  );
}

class _RecipeEditAssistantSheet extends ConsumerStatefulWidget {
  const _RecipeEditAssistantSheet({required this.recipe});

  final RecipeFormData recipe;

  @override
  ConsumerState<_RecipeEditAssistantSheet> createState() =>
      _RecipeEditAssistantSheetState();
}

class _RecipeEditAssistantSheetState
    extends ConsumerState<_RecipeEditAssistantSheet> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final _speechSession = RecipeSpeechSession.instance;

  String? _error;
  bool _speechUnavailable = false;
  bool _listening = false;
  bool _speechInitInFlight = false;
  bool _dictationStarting = false;
  bool _applying = false;
  String _dictationPrefix = '';

  SpeechToText get _speech => _speechSession.speech;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _speechSession.detach(onStatus: _onSpeechStatus, onError: _onSpeechError);
    unawaited(_speech.stop());
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  bool get _canApply =>
      _controller.text.trim().isNotEmpty && !_listening && !_applying;

  Future<bool> _ensureSpeechReady() async {
    if (_speechUnavailable) return false;
    if (_speechInitInFlight) return false;

    _speechInitInFlight = true;
    _speechSession.attach(onStatus: _onSpeechStatus, onError: _onSpeechError);
    try {
      final available = await _speechSession.ensureInitialized();
      if (!mounted) return false;
      setState(() {
        _speechUnavailable = !available;
        if (!available) {
          _error = context.l10n.recipeAssistantSpeechUnavailable;
        }
      });
      return available;
    } catch (_) {
      if (!mounted) return false;
      setState(() {
        _speechUnavailable = true;
        _error = context.l10n.recipeAssistantSpeechUnavailable;
      });
      return false;
    } finally {
      _speechInitInFlight = false;
    }
  }

  void _onSpeechStatus(String status) {
    if (!mounted) return;
    final listening = status == SpeechToText.listeningStatus;
    if (_listening != listening) {
      setState(() => _listening = listening);
    }
  }

  void _onSpeechError(SpeechRecognitionError error) {
    if (!mounted) return;
    setState(() {
      _listening = false;
      if (error.permanent) {
        _speechUnavailable = true;
        _error = context.l10n.recipeAssistantSpeechUnavailable;
      } else {
        _error = context.l10n.recipeAssistantSpeechFailed;
      }
    });
  }

  Future<String?> _speechLocaleId() async {
    final appLocale = Localizations.localeOf(context);
    final locales = await _speech.locales();
    if (locales.isEmpty) return null;

    final language = appLocale.languageCode.toLowerCase();
    final country = appLocale.countryCode?.toLowerCase();

    if (country != null && country.isNotEmpty) {
      final exact = '$language-$country';
      for (final locale in locales) {
        if (locale.localeId.toLowerCase() == exact) {
          return locale.localeId;
        }
      }
    }

    for (final locale in locales) {
      final id = locale.localeId.toLowerCase();
      if (id == language ||
          id.startsWith('$language-') ||
          id.startsWith('${language}_')) {
        return locale.localeId;
      }
    }

    return (await _speech.systemLocale())?.localeId;
  }

  void _applyDictationText(String spoken, {required bool isFinal}) {
    final spokenTrimmed = spoken.trim();
    String combined;
    if (_dictationPrefix.isEmpty) {
      combined = spokenTrimmed;
    } else if (spokenTrimmed.isEmpty) {
      combined = _dictationPrefix;
    } else {
      combined = '$_dictationPrefix $spokenTrimmed';
    }

    if (combined.length > maxRecipeAssistantPromptLength) {
      combined = combined.substring(0, maxRecipeAssistantPromptLength);
    }

    _controller.value = TextEditingValue(
      text: combined,
      selection: TextSelection.collapsed(offset: combined.length),
    );

    if (isFinal) {
      _dictationPrefix = combined.trimRight();
    }
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    if (!mounted) return;
    _applyDictationText(result.recognizedWords, isFinal: result.finalResult);
  }

  Future<void> _toggleDictation() async {
    if (_dictationStarting || _applying) return;

    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }

    setState(() {
      _dictationStarting = true;
      _error = null;
    });
    try {
      final ready = await _ensureSpeechReady();
      if (!ready || !mounted) return;

      _dictationPrefix = _controller.text.trimRight();
      final localeId = await _speechLocaleId();
      if (!mounted) return;

      try {
        await _speech.listen(
          onResult: _onSpeechResult,
          listenOptions: SpeechListenOptions(
            partialResults: true,
            cancelOnError: true,
            listenMode: ListenMode.confirmation,
            localeId: localeId,
          ),
        );
        if (mounted) setState(() => _listening = true);
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _listening = false;
          _error = context.l10n.recipeAssistantSpeechFailed;
        });
      }
    } finally {
      if (mounted) setState(() => _dictationStarting = false);
    }
  }

  Future<void> _apply() async {
    if (!_canApply) return;

    if (_listening) {
      await _speech.stop();
      if (!mounted) return;
      setState(() => _listening = false);
    }

    final l10n = context.l10n;
    final instruction = _controller.text.trim();
    final validationError = validateRecipeEditInstruction(instruction);
    if (validationError != null) {
      setState(() {
        _error = resolveRecipeAssistantError(validationError, l10n);
      });
      return;
    }

    final navigator = Navigator.of(context);

    setState(() {
      _applying = true;
      _error = null;
    });

    List<String> userAllergens;
    CookingPreferences cookingPreferences;
    try {
      final profile = await ref.read(profileProvider.future);
      userAllergens = profile?.allergens ?? const <String>[];
      cookingPreferences =
          profile?.cookingPreferences ?? const CookingPreferences();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _applying = false;
        _error = l10n.genericErrorMessage;
      });
      return;
    }
    if (!mounted) return;

    try {
      final repo = ref.read(recipeAssistantRepositoryProvider);
      final updated =
          await runWithRecipeAssistantBlockingOverlay<EditedRecipeResult>(
            context: context,
            message: l10n.editRecipeAssistantBlocking,
            task: () => repo.editRecipe(
              recipe: widget.recipe,
              instruction: instruction,
              userAllergens: userAllergens,
              cookingPreferences: cookingPreferences,
            ),
          );
      if (!mounted) return;
      final adjustedAllergens = inferAdjustedAllergens(
        adjustedAllergens: updated.adjustedAllergens,
        allergenAdjustments: updated.allergenAdjustments,
        userAllergens: userAllergens,
        title: updated.formData.title,
      );
      navigator.pop(
        EditedRecipeResult(
          formData: updated.formData,
          allergenAdjustments: updated.allergenAdjustments,
          adjustedAllergens: adjustedAllergens,
        ),
      );
    } on RecipeAssistantAllergenConflictException catch (error) {
      if (!mounted) return;
      setState(() => _applying = false);
      final keys = error.conflictingAllergens.isNotEmpty
          ? error.conflictingAllergens
          : userAllergens;
      await _showAllergenConflictDialog(keys);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = resolveRecipeAssistantError(
          error.toString().replaceFirst('Exception: ', ''),
          l10n,
        );
      });
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  Future<void> _showAllergenConflictDialog(List<String> allergenKeys) async {
    final l10n = context.l10n;
    final messages = allergenConflictMessages(l10n, allergenKeys);
    await showAdaptiveDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.allergenConflictTitle),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final message in messages)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(message),
                ),
              const SizedBox(height: 4),
              Text(l10n.allergenConfigureInProfileHint),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.understood),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isOffline = ref.watch(isOfflineProvider);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.editRecipeAssistantTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.editRecipeAssistantDescription,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            FilledButton.tonalIcon(
              onPressed:
                  isOffline ||
                      _applying ||
                      _speechUnavailable ||
                      _dictationStarting
                  ? null
                  : () => unawaited(_toggleDictation()),
              style: _listening
                  ? FilledButton.styleFrom(
                      backgroundColor: colorScheme.errorContainer,
                      foregroundColor: colorScheme.onErrorContainer,
                      minimumSize: const Size.fromHeight(56),
                    )
                  : FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                    ),
              icon: Icon(_listening ? Icons.stop_circle_outlined : Icons.mic),
              label: Text(
                _listening
                    ? l10n.recipeAssistantStopDictation
                    : l10n.recipeAssistantDictate,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              focusNode: _focusNode,
              enabled: !isOffline && !_listening && !_applying,
              maxLines: 5,
              minLines: 3,
              maxLength: maxRecipeAssistantPromptLength,
              maxLengthEnforcement: MaxLengthEnforcement.enforced,
              inputFormatters: [
                LengthLimitingTextInputFormatter(
                  maxRecipeAssistantPromptLength,
                ),
              ],
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                hintText: _listening
                    ? l10n.recipeAssistantListening
                    : l10n.editRecipeAssistantHint,
                border: const OutlineInputBorder(),
                errorText: _error,
              ),
              onSubmitted: (_) {
                if (!isOffline && _canApply) unawaited(_apply());
              },
            ),
            if (isOffline) ...[
              const SizedBox(height: 8),
              Text(
                l10n.recipeAssistantOffline,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: isOffline || !_canApply
                  ? null
                  : () => unawaited(_apply()),
              icon: _applying
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome),
              label: Text(l10n.editRecipeAssistantApply),
            ),
          ],
        ),
      ),
    );
  }
}
