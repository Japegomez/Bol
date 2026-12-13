import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_planner/core/locale/l10n_extension.dart';
import 'package:meal_planner/core/offline/can_edit_offline_provider.dart';
import 'package:meal_planner/features/recipes/data/recipe_assistant_repository.dart';
import 'package:meal_planner/features/recipes/domain/recipe_form_data.dart';
import 'package:meal_planner/features/recipes/presentation/speech/recipe_speech_session.dart';
import 'package:meal_planner/features/recipes/presentation/widgets/recipe_assistant_prompt_sheet.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

enum RecipeDictateSection { ingredients, steps }

Future<List<IngredientFormItem>?> showRecipeDictateIngredientsSheet(
  BuildContext context,
) {
  return showModalBottomSheet<List<IngredientFormItem>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => const _RecipeDictateSheet<IngredientFormItem>(
      section: RecipeDictateSection.ingredients,
    ),
  );
}

Future<List<StepFormItem>?> showRecipeDictateStepsSheet(BuildContext context) {
  return showModalBottomSheet<List<StepFormItem>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => const _RecipeDictateSheet<StepFormItem>(
      section: RecipeDictateSection.steps,
    ),
  );
}

class _RecipeDictateSheet<T> extends ConsumerStatefulWidget {
  const _RecipeDictateSheet({required this.section});

  final RecipeDictateSection section;

  @override
  ConsumerState<_RecipeDictateSheet<T>> createState() =>
      _RecipeDictateSheetState<T>();
}

class _RecipeDictateSheetState<T>
    extends ConsumerState<_RecipeDictateSheet<T>> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final _speechSession = RecipeSpeechSession.instance;

  String? _error;
  bool _speechUnavailable = false;
  bool _listening = false;
  bool _speechInitInFlight = false;
  bool _dictationStarting = false;
  bool _converting = false;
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

  bool get _canConvert =>
      _controller.text.trim().isNotEmpty && !_listening && !_converting;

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

    if (combined.length > maxRecipeDictateTextLength) {
      combined = combined.substring(0, maxRecipeDictateTextLength);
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
    if (_dictationStarting || _converting) return;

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

  Future<void> _convert() async {
    if (!_canConvert) return;

    if (_listening) {
      await _speech.stop();
      if (!mounted) return;
      setState(() => _listening = false);
    }

    final text = _controller.text.trim();
    final validationError = validateDictateParseText(text);
    if (validationError != null) {
      setState(() => _error = validationError);
      return;
    }

    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    final blockingMessage = widget.section == RecipeDictateSection.ingredients
        ? l10n.dictateBlockingIngredients
        : l10n.dictateBlockingSteps;

    setState(() {
      _converting = true;
      _error = null;
    });

    try {
      final repo = ref.read(recipeAssistantRepositoryProvider);
      if (widget.section == RecipeDictateSection.ingredients) {
        final result =
            await runWithRecipeAssistantBlockingOverlay<
              List<IngredientFormItem>
            >(
              context: context,
              message: blockingMessage,
              task: () => repo.parseIngredientsFromText(text),
            );
        if (!mounted) return;
        navigator.pop(result);
      } else {
        final result =
            await runWithRecipeAssistantBlockingOverlay<List<StepFormItem>>(
              context: context,
              message: blockingMessage,
              task: () => repo.parseStepsFromText(text),
            );
        if (!mounted) return;
        navigator.pop(result);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = resolveRecipeAssistantError(
          error.toString().replaceFirst('Exception: ', ''),
          l10n,
        );
      });
    } finally {
      if (mounted) setState(() => _converting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isOffline = ref.watch(isOfflineProvider);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final colorScheme = Theme.of(context).colorScheme;
    final isIngredients = widget.section == RecipeDictateSection.ingredients;

    final title = isIngredients
        ? l10n.dictateIngredientsSheetTitle
        : l10n.dictateStepsSheetTitle;
    final hint = _listening
        ? l10n.recipeAssistantListening
        : (isIngredients ? l10n.dictateIngredientsHint : l10n.dictateStepsHint);

    final resolvedError = _error == null
        ? null
        : resolveRecipeAssistantError(_error!, l10n);

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            focusNode: _focusNode,
            enabled: !isOffline && !_listening && !_converting,
            maxLines: 8,
            minLines: 4,
            maxLength: maxRecipeDictateTextLength,
            maxLengthEnforcement: MaxLengthEnforcement.enforced,
            inputFormatters: [
              LengthLimitingTextInputFormatter(maxRecipeDictateTextLength),
            ],
            decoration: InputDecoration(
              hintText: hint,
              border: const OutlineInputBorder(),
              errorText: resolvedError,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton.filledTonal(
                onPressed:
                    isOffline ||
                        _converting ||
                        _speechUnavailable ||
                        _dictationStarting
                    ? null
                    : () => unawaited(_toggleDictation()),
                tooltip: _listening
                    ? l10n.dictateStopMicTooltip
                    : l10n.dictateMicTooltip,
                style: _listening
                    ? IconButton.styleFrom(
                        backgroundColor: colorScheme.errorContainer,
                        foregroundColor: colorScheme.onErrorContainer,
                      )
                    : null,
                icon: Icon(_listening ? Icons.mic : Icons.mic_none),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: isOffline || !_canConvert
                    ? null
                    : () => unawaited(_convert()),
                icon: _converting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.auto_awesome_outlined),
                label: Text(l10n.dictateConvertWithAssistant),
              ),
            ],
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
        ],
      ),
    );
  }
}
