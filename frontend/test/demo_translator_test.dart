import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/demo_translator.dart';

void main() {
  group('DemoTranslator', () {
    test('translates an English phrase into native script', () {
      final res = DemoTranslator.translate(
        text: 'I need water',
        targetLanguages: const ['kn', 'hi', 'ta', 'te'],
      );
      final translations = res['translations'] as List<dynamic>;
      expect(translations, hasLength(4));
      final kn = translations.first as Map<String, dynamic>;
      expect(kn['target_language'], 'kn');
      expect(kn['translated_text'], 'ನನಗೆ ನೀರು ಬೇಕು');
      expect(kn['transliteration'], isNotEmpty);
    });

    test('understands slang and romanized input', () {
      expect(DemoTranslator.matchKey('bhai please paani dena'), 'need_water');
      expect(DemoTranslator.matchKey('paani do'), 'need_water');
      expect(DemoTranslator.matchKey('neeru beku'), 'need_water');
      expect(DemoTranslator.matchKey('I need water please'), 'need_water');
      expect(DemoTranslator.matchKey('doctor ko bulao'), 'doctor');
    });

    test('handles unknown text gracefully', () {
      final res = DemoTranslator.translate(
        text: 'zxcvbnm',
        targetLanguages: const ['kn', 'hi'],
      );
      expect(res['demo'], isTrue);
      expect((res['translations'] as List).length, 2);
    });
  });
}
