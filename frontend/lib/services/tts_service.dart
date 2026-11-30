import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../core/constants/app_constants.dart';
import 'tts_player_stub.dart'
    if (dart.library.js_interop) 'tts_player_web.dart'
    if (dart.library.io) 'tts_player_io.dart';

class TtsService {
  final FlutterTts _tts = FlutterTts();
  bool _isInitialized = false;

  static const Map<String, String> languageLocales = {
    'en': 'en-IN',
    'kn': 'kn-IN',
    'hi': 'hi-IN',
    'ta': 'ta-IN',
    'te': 'te-IN',
    'ml': 'ml-IN',
    'mr': 'mr-IN',
    'bn': 'bn-IN',
    'gu': 'gu-IN',
    'pa': 'pa-IN',
    'or': 'or-IN',
    'as': 'as-IN',
    'ur': 'ur-IN',
    'kok': 'kok-IN',
    'mai': 'mai-IN',
    'ne': 'ne-IN',
    'sa': 'sa-IN',
    'doi': 'doi-IN',
    'ks': 'ks-IN',
    'sd': 'sd-IN',
    'sat': 'sat-IN',
    'brx': 'brx-IN',
    'mni': 'mni-IN',
  };

  static String resolveLocale(String language) {
    return languageLocales[language.toLowerCase()] ?? 'en-IN';
  }

  Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      _isInitialized = true;
    } catch (_) {
      // Gracefully ignore on unsupported desktop platforms
    }
  }

  Future<void> speak(String text, {String language = 'en'}) async {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return;

    if (kIsWeb || defaultTargetPlatform == TargetPlatform.linux) {
      final url =
          '${AppConstants.resolveApiBaseUrl()}/api/v1/tts/speak?text=${Uri.encodeQueryComponent(cleaned)}&lang=${Uri.encodeQueryComponent(language)}';
      final played = await playBackendTtsUrl(url);
      if (played) return;
    }

    await initialize();
    try {
      await _tts.setLanguage(resolveLocale(language));
      await _tts.speak(cleaned);
    } catch (_) {
      // Gracefully ignore
    }
  }

  Future<void> stop() async {
    if (kIsWeb || defaultTargetPlatform == TargetPlatform.linux) {
      stopBackendTtsAudio();
    }
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
