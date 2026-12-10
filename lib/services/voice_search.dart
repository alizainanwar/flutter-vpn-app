import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Voice search: speak a country name, the server list filters.
/// The screen talks to [VoiceSearchService] only — never to the
/// plugin directly — so tests can inject a fake recognizer.
///
/// The recognizer needs the microphone permission (RECORD_AUDIO in
/// the Android manifest); [VoiceSearchService.initialize] asks for
/// it. Listening ends on a final result, on [VoiceSearchService.stop],
/// or after a pause — the done callback fires in all three cases,
/// so the UI never stays stuck on "listening".

/// The small surface of the recognizer the app needs.
abstract class SpeechRecognizer {
  bool get isListening;

  Future<bool> initialize({void Function(String status)? onStatus});

  Future<void> listen({
    required void Function(String words, bool finalResult) onResult,
  });

  Future<void> stop();
}

/// Real recognizer backed by the speech_to_text plugin.
class PlatformSpeechRecognizer implements SpeechRecognizer {
  PlatformSpeechRecognizer({SpeechToText? speech})
      : _speech = speech ?? SpeechToText();

  final SpeechToText _speech;

  @override
  bool get isListening => _speech.isListening;

  @override
  Future<bool> initialize({void Function(String status)? onStatus}) async {
    try {
      return await _speech.initialize(onStatus: onStatus);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> listen({
    required void Function(String words, bool finalResult) onResult,
  }) async {
    await _speech.listen(
      onResult: (result) => onResult(result.recognizedWords, result.finalResult),
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3),
      partialResults: true,
    );
  }

  @override
  Future<void> stop() async {
    try {
      await _speech.stop();
    } catch (_) {}
  }
}

class VoiceSearchService {
  VoiceSearchService({SpeechRecognizer? recognizer})
      : _recognizer = recognizer ?? PlatformSpeechRecognizer();

  final SpeechRecognizer _recognizer;

  VoidCallback? _onDone;

  bool get isListening => _recognizer.isListening;

  /// Sets up the recognizer (asks for the mic permission on Android).
  /// Returns false when speech recognition is unavailable.
  Future<bool> initialize() async {
    try {
      return await _recognizer.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            _onDone?.call();
          }
        },
      );
    } catch (_) {
      return false;
    }
  }

  /// Listens until a final result arrives. [onResult] gets every
  /// partial and final transcript; [onDone] fires when the session
  /// ends for any reason.
  Future<void> listen({
    required void Function(String words) onResult,
    required VoidCallback onDone,
  }) async {
    _onDone = onDone;
    try {
      await _recognizer.listen(
        onResult: (words, finalResult) {
          onResult(words);
          if (finalResult) onDone();
        },
      );
    } catch (_) {
      onDone();
    }
  }

  Future<void> stop() async {
    try {
      await _recognizer.stop();
    } catch (_) {}
  }
}
