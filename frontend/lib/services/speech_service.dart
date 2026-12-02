import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../core/constants/app_constants.dart';
import 'speech_recorder_stub.dart'
    if (dart.library.io) 'speech_recorder_io.dart';
import 'speech_transcript.dart';

typedef SpeechResultCallback = void Function(String words, bool isFinal);

class SpeechRecognitionService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isAvailable = false;
  bool _isListening = false;
  bool _usingLinuxMic = false;
  String _activeLang = 'en';
  SpeechResultCallback? _linuxCallback;
  SpeechTranscript? _lastTranscript;
  void Function(String message)? _onError;

  SpeechTranscript? get lastTranscript => _lastTranscript;

  static const Map<String, String> languageLocales = {
    'en': 'en_IN',
    'kn': 'kn_IN',
    'hi': 'hi_IN',
    'ta': 'ta_IN',
    'te': 'te_IN',
    'ml': 'ml_IN',
    'mr': 'mr_IN',
    'bn': 'bn_IN',
    'gu': 'gu_IN',
    'pa': 'pa_IN',
    'or': 'or_IN',
    'as': 'as_IN',
    'ur': 'ur_IN',
    'kok': 'kok_IN',
    'mai': 'mai_IN',
    'ne': 'ne_IN',
    'sa': 'sa_IN',
    'doi': 'doi_IN',
    'ks': 'ks_IN',
    'sd': 'sd_IN',
    'sat': 'sat_IN',
    'brx': 'brx_IN',
    'mni': 'mni_IN',
  };

  static String resolveLocale(String languageCode) {
    return languageLocales[languageCode.toLowerCase()] ?? 'en_IN';
  }

  bool get isListening => _isListening;
  bool get isAvailable => _isAvailable;

  Future<bool> initialize({void Function(String message)? onError}) async {
    _onError = onError;
    try {
      _isAvailable = await _speech.initialize(
        onError: (val) {
          _isListening = false;
          _onError?.call(val.errorMsg);
        },
        onStatus: (val) {
          if (val == 'done' || val == 'notListening') {
            _isListening = false;
          }
        },
      );
      return _isAvailable;
    } catch (e) {
      _isAvailable = false;
      return false;
    }
  }

  Future<void> startListening({
    required String languageCode,
    required SpeechResultCallback onResult,
    void Function(String message)? onError,
  }) async {
    _activeLang = languageCode;
    _lastTranscript = null;
    _onError = onError;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.linux) {
      final started = await startLinuxMicRecording();
      if (started) {
        _usingLinuxMic = true;
        _isListening = true;
        _linuxCallback = onResult;
        return;
      }
    }

    if (!_isAvailable) {
      final ok = await initialize();
      if (!ok) {
        // Fallback simulation for desktop/test platforms
        _isListening = true;
        return;
      }
    }

    final localeId = resolveLocale(languageCode);
    _isListening = true;

    try {
      await _speech.listen(
        onResult: (result) {
          final transcript = SpeechTranscript(
            rawText: result.recognizedWords,
            text: result.recognizedWords,
            language: languageCode,
          );
          _lastTranscript = transcript;
          onResult(transcript.text, result.finalResult);
        },
        localeId: localeId,
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
      );
    } catch (_) {
      // Fallback
    }
  }

  Future<void> stopListening() async {
    _isListening = false;
    if (_usingLinuxMic) {
      _usingLinuxMic = false;
      final cb = _linuxCallback;
      _linuxCallback = null;
      final transcript = await stopLinuxMicRecordingAndTranscribe(
        apiBaseUrl: AppConstants.resolveApiBaseUrl(),
        languageCode: _activeLang,
      );
      if (transcript != null) {
        _lastTranscript = transcript;
        if (transcript.text.isNotEmpty && cb != null) {
          cb(transcript.text, true);
        }
      }
      return;
    }
    try {
      await _speech.stop();
    } catch (_) {}
  }
}
