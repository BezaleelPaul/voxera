import 'demo_data.dart';

/// Offline demo translator.
///
/// The hosted demo normally talks to the FastAPI backend, but when that
/// backend is unreachable (cold start, no network, or the free tier sleeping)
/// we still want the live site to demonstrate real multilingual output. This
/// uses the bundled pan-Indian lexicon so Kannada/Hindi/Tamil/Telugu (and more)
/// always render in native script with a pronunciation guide.
class DemoTranslator {
  static final RegExp _noise = RegExp(r'[^a-z0-9\u0900-\u0DFF\s]');
  static final RegExp _spaces = RegExp(r'\s+');

  static String _norm(String s) => s
      .toLowerCase()
      .replaceAll(_noise, ' ')
      .replaceAll(_spaces, ' ')
      .trim();

  static const Map<String, List<String>> _scriptRanges = {
    'kn': ['\u0C80', '\u0CFF'],
    'hi': ['\u0900', '\u097F'],
    'ta': ['\u0B80', '\u0BFF'],
    'te': ['\u0C00', '\u0C7F'],
    'ml': ['\u0D00', '\u0D7F'],
    'bn': ['\u0980', '\u09FF'],
    'gu': ['\u0A80', '\u0AFF'],
    'pa': ['\u0A00', '\u0A7F'],
    'or': ['\u0B00', '\u0B7F'],
  };

  /// Best-guess source language from the native script, defaulting to English.
  static String detectLanguage(String text) {
    for (final entry in _scriptRanges.entries) {
      final lo = entry.value[0].codeUnitAt(0);
      final hi = entry.value[1].codeUnitAt(0);
      for (final rune in text.runes) {
        if (rune >= lo && rune <= hi) return entry.key;
      }
    }
    return 'en';
  }

  /// Resolves an input phrase to a canonical demo intent.
  static String? matchKey(String input) {
    final n = _norm(input);
    if (n.isEmpty) return null;

    final direct = demoAliases[n];
    if (direct != null && demoPhrases.containsKey(direct)) return direct;

    for (final p in demoPhrases.values) {
      if (_norm(p.english) == n) return p.key;
    }
    for (final p in demoPhrases.values) {
      for (final t in p.translations.values) {
        if (_norm(t.native) == n || _norm(t.roman) == n) return p.key;
      }
    }

    // Fuzzy token coverage over the alias table (handles "bhai please paani
    // dena" or "i need water please" without a full backend).
    final tokens = n.split(' ').where((w) => w.isNotEmpty).toSet();
    String? bestKey;
    var bestScore = 0.0;
    for (final entry in demoAliases.entries) {
      final aliasTokens =
          entry.key.split(' ').where((w) => w.isNotEmpty).toSet();
      if (aliasTokens.isEmpty) continue;
      final overlap = aliasTokens.intersection(tokens).length;
      final score = overlap / aliasTokens.length;
      if (score > bestScore) {
        bestScore = score;
        bestKey = entry.value;
      }
    }
    if (bestScore >= 0.75 && bestKey != null) return bestKey;
    return null;
  }

  /// Returns a `translateBatch`-shaped response entirely from bundled data.
  static Map<String, dynamic> translate({
    required String text,
    required List<String> targetLanguages,
  }) {
    final key = matchKey(text) ?? 'hello';
    final phrase = demoPhrases[key] ?? demoPhrases.values.first;
    final targets = targetLanguages.isEmpty
        ? const ['kn', 'hi', 'ta', 'te']
        : targetLanguages;

    final translations = <Map<String, dynamic>>[];
    for (final lang in targets) {
      final t = phrase.translations[lang];
      if (t == null) continue;
      translations.add({
        'target_language': lang,
        'translated_text': t.native,
        'transliteration': t.roman,
        'confidence': 0.99,
        'translation_tier': 'offline_demo',
      });
    }

    return {
      'original_text': text,
      'source_language': detectLanguage(text),
      'detected_intent': key,
      'demo': true,
      'translations': translations,
    };
  }
}
