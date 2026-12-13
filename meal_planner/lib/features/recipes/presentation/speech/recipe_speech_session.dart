import 'package:speech_to_text/speech_to_text.dart';

/// Shared [SpeechToText] owner so status/error callbacks always reach the
/// currently attached sheet. `SpeechToText.initialize` keeps the first
/// listeners forever; we forward through mutable attach slots instead.
class RecipeSpeechSession {
  RecipeSpeechSession._();

  static final instance = RecipeSpeechSession._();

  final SpeechToText speech = SpeechToText();

  SpeechStatusListener? _onStatus;
  SpeechErrorListener? _onError;
  Future<bool>? _initFuture;
  bool _available = false;

  void attach({
    required SpeechStatusListener onStatus,
    required SpeechErrorListener onError,
  }) {
    _onStatus = onStatus;
    _onError = onError;
  }

  void detach({SpeechStatusListener? onStatus, SpeechErrorListener? onError}) {
    if (onStatus != null && identical(_onStatus, onStatus)) {
      _onStatus = null;
    }
    if (onError != null && identical(_onError, onError)) {
      _onError = null;
    }
  }

  /// Initializes once; subsequent calls reuse the engine but use the latest
  /// [attach]ed listeners.
  Future<bool> ensureInitialized() {
    return _initFuture ??= _initialize();
  }

  Future<bool> _initialize() async {
    _available = await speech.initialize(
      onStatus: (status) => _onStatus?.call(status),
      onError: (error) => _onError?.call(error),
    );
    return _available;
  }
}
