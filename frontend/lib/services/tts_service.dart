import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  final FlutterTts _tts = FlutterTts();
  bool _isInitialized = false;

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
    await initialize();
    try {
      // Map language codes
      String locale = 'en-US';
      if (language == 'kn') {
        locale = 'kn-IN';
      } else if (language == 'hi') {
        locale = 'hi-IN';
      }
      await _tts.setLanguage(locale);
      await _tts.speak(text);
    } catch (_) {
      // Gracefully ignore
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
