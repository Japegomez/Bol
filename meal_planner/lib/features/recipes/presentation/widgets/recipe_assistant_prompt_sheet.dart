import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_planner/core/locale/l10n_extension.dart';
import 'package:meal_planner/core/offline/can_edit_offline_provider.dart';
import 'package:meal_planner/features/recipes/data/recipe_assistant_repository.dart';
import 'package:meal_planner/features/recipes/domain/recipe_form_data.dart';
import 'package:meal_planner/features/recipes/presentation/speech/recipe_speech_session.dart';
import 'package:meal_planner/l10n/app_localizations.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

String resolveRecipeAssistantError(String error, AppLocalizations l10n) {
  return switch (error) {
    recipeAssistantNotRecipeRequestKey => l10n.recipeAssistantNotRecipeRequest,
    recipeAssistantRateLimitedKey => l10n.recipeAssistantRateLimited,
    recipeAssistantDailyLimitKey => l10n.recipeAssistantDailyLimitReached,
    recipeAssistantTooFastKey => l10n.recipeAssistantTooFast,
    recipeAssistantServiceAtCapacityKey =>
      l10n.recipeAssistantServiceAtCapacity,
    recipeAssistantOfflineKey => l10n.recipeAssistantOffline,
    recipeAssistantNotConfiguredKey => l10n.recipeAssistantNotConfigured,
    recipeAssistantTimeoutKey => l10n.recipeAssistantTimeout,
    recipeAssistantPromptTooLongKey => l10n.recipeAssistantPromptTooLong,
    recipeAssistantMissingInputKey => l10n.recipeAssistantMissingInput,
    recipeAssistantImageTooLargeKey => l10n.recipeAssistantImageTooLarge,
    recipeAssistantInvalidImageKey => l10n.recipeAssistantInvalidImage,
    _ => l10n.recipeAssistantFailed,
  };
}

/// Runs [task] while showing a full-screen modal that blocks all app interaction.
Future<T> runWithRecipeAssistantBlockingOverlay<T>({
  required BuildContext context,
  required String message,
  required Future<T> Function() task,
}) async {
  final navigator = Navigator.of(context, rootNavigator: true);

  showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black54,
    useRootNavigator: true,
    pageBuilder: (dialogContext, _, _) => PopScope(
      canPop: false,
      child: Center(
        child: Card(
          margin: const EdgeInsets.symmetric(horizontal: 32),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 20),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: Theme.of(dialogContext).textTheme.bodyLarge,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  try {
    return await task();
  } finally {
    if (navigator.mounted) {
      navigator.pop();
    }
  }
}

/// Returns the user's prompt input, or `null` if the sheet was dismissed.
Future<RecipeAssistantPromptInput?> showRecipeAssistantPromptSheet(
  BuildContext context,
) {
  return showModalBottomSheet<RecipeAssistantPromptInput>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => const _RecipeAssistantPromptSheet(),
  );
}

class _RecipeAssistantPromptSheet extends ConsumerStatefulWidget {
  const _RecipeAssistantPromptSheet();

  @override
  ConsumerState<_RecipeAssistantPromptSheet> createState() =>
      _RecipeAssistantPromptSheetState();
}

class _RecipeAssistantPromptSheetState
    extends ConsumerState<_RecipeAssistantPromptSheet> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final _speechSession = RecipeSpeechSession.instance;

  String? _error;

  bool _speechUnavailable = false;
  bool _listening = false;
  bool _speechInitInFlight = false;
  bool _dictationStarting = false;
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

  bool get _canSubmit => _controller.text.trim().isNotEmpty;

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
    if (_dictationStarting) return;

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

  Future<void> _submit() async {
    if (!_canSubmit) return;
    if (_listening) {
      await _speech.stop();
    }
    if (!mounted) return;
    Navigator.pop(
      context,
      RecipeAssistantPromptInput(prompt: _controller.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isOffline = ref.watch(isOfflineProvider);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final canGenerate = !isOffline && _canSubmit && !_listening;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.recipeAssistantTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.recipeAssistantDescription,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          FilledButton.tonalIcon(
            onPressed: isOffline || _speechUnavailable || _dictationStarting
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
            enabled: !isOffline && !_listening,
            maxLines: 5,
            minLines: 3,
            maxLength: maxRecipeAssistantPromptLength,
            maxLengthEnforcement: MaxLengthEnforcement.enforced,
            inputFormatters: [
              LengthLimitingTextInputFormatter(maxRecipeAssistantPromptLength),
            ],
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              hintText: _listening
                  ? l10n.recipeAssistantListening
                  : l10n.recipeAssistantPromptHint,
              border: const OutlineInputBorder(),
              errorText: _error,
            ),
            onSubmitted: (_) {
              if (!_listening) unawaited(_submit());
            },
          ),
          if (isOffline) ...[
            const SizedBox(height: 8),
            Text(
              l10n.recipeAssistantOffline,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: canGenerate ? () => unawaited(_submit()) : null,
            icon: const Icon(Icons.auto_awesome),
            label: Text(l10n.recipeAssistantGenerate),
          ),
        ],
      ),
    );
  }
}

Future<void> generateNutritionWithAssistant({
  required WidgetRef ref,
  required BuildContext context,
  required String title,
  required int servings,
  required List<IngredientFormItem> ingredients,
  required FutureOr<void> Function(NutritionFormData nutrition) onSuccess,
  NutritionFormData? existingNutrition,
}) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);

  NutritionFormData nutrition;
  try {
    nutrition = await runWithRecipeAssistantBlockingOverlay(
      context: context,
      message: l10n.recipeAssistantBlockingNutrition,
      task: () => ref
          .read(recipeAssistantRepositoryProvider)
          .generateNutrition(
            title: title,
            servings: servings,
            ingredients: ingredients,
            existingNutrition: existingNutrition,
          ),
    );
  } catch (error) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          resolveRecipeAssistantError(
            error.toString().replaceFirst('Exception: ', ''),
            l10n,
          ),
        ),
      ),
    );
    return;
  }

  try {
    await onSuccess(nutrition);
  } catch (error) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          resolveRecipeAssistantError(
            error.toString().replaceFirst('Exception: ', ''),
            l10n,
          ),
        ),
      ),
    );
  }
}

Future<void> generateTagsWithAssistant({
  required WidgetRef ref,
  required BuildContext context,
  required String title,
  required int servings,
  required List<IngredientFormItem> ingredients,
  required FutureOr<void> Function(List<String> tags) onSuccess,
  List<StepFormItem> steps = const [],
  int? prepTime,
  int? cookTime,
  String? tips,
  List<String>? existingTags,
}) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);

  List<String> tags;
  try {
    tags = await runWithRecipeAssistantBlockingOverlay(
      context: context,
      message: l10n.recipeAssistantBlockingTags,
      task: () => ref
          .read(recipeAssistantRepositoryProvider)
          .generateTags(
            title: title,
            servings: servings,
            ingredients: ingredients,
            steps: steps,
            prepTime: prepTime,
            cookTime: cookTime,
            tips: tips,
            existingTags: existingTags,
          ),
    );
  } catch (error) {
    if (!context.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          resolveRecipeAssistantError(
            error.toString().replaceFirst('Exception: ', ''),
            l10n,
          ),
        ),
      ),
    );
    return;
  }

  try {
    await onSuccess(tags);
  } catch (_) {
    if (!context.mounted) return;
    messenger.showSnackBar(SnackBar(content: Text(l10n.genericErrorMessage)));
  }
}
