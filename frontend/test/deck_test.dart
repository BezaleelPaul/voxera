import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:frontend/providers/profile_provider.dart';
import 'package:frontend/providers/room_provider.dart';
import 'package:frontend/screens/deck/deck_screen.dart';
import 'package:frontend/services/api_service.dart';
import 'package:frontend/services/tts_service.dart';

class _FakeApi extends ApiService {
  @override
  Future<Map<String, dynamic>> translate({
    required String text,
    required String sourceLang,
    required String targetLang,
    String? targetDialect,
  }) async {
    return {
      'original_text': text,
      'translated_text': 'ನನಗೆ ನೀರು ಬೇಕು',
      'transliteration': 'Nanage neeru beku',
      'source_language': 'en',
      'target_language': 'kn',
      'confidence': 0.98,
      'translation_tier': 'phrase_matrix',
    };
  }

  @override
  Future<Map<String, dynamic>> translateBatch({
    required String text,
    required String sourceLang,
    required List<String> targetLanguages,
    String? targetDialect,
  }) async {
    return {
      'original_text': text,
      'source_language': 'en',
      'translations': [
        await translate(
          text: text,
          sourceLang: sourceLang,
          targetLang: 'kn',
        ),
      ],
    };
  }
}

class _DownApi extends ApiService {
  @override
  Future<Map<String, dynamic>> translateBatch({
    required String text,
    required String sourceLang,
    required List<String> targetLanguages,
    String? targetDialect,
  }) async {
    throw Exception('backend offline');
  }
}

class _SilentTts extends TtsService {
  @override
  Future<void> speak(String text, {String language = 'en'}) async {}
}

void main() {
  testWidgets('Deck turns an example into a live output card', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          apiServiceProvider.overrideWithValue(_FakeApi()),
          ttsServiceProvider.overrideWithValue(_SilentTts()),
        ],
        child: const MaterialApp(home: DeckScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('Everything you say lands here'), findsOneWidget);

    await tester.tap(find.text('I need water'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.text('ನನಗೆ ನೀರು ಬೇಕು'), findsOneWidget);
    expect(find.text('Nanage neeru beku'), findsOneWidget);
    expect(find.text('Everything you say lands here'), findsNothing);
    expect(find.textContaining('1 output'), findsOneWidget);
  });

  testWidgets('Deck falls back to bundled demo output when backend is down',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          apiServiceProvider.overrideWithValue(_DownApi()),
          ttsServiceProvider.overrideWithValue(_SilentTts()),
        ],
        child: const MaterialApp(home: DeckScreen()),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('I need water'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.text('ನನಗೆ ನೀರು ಬೇಕು'), findsOneWidget);
    expect(find.text('Nanage neeru beku'), findsOneWidget);
    expect(find.textContaining('Demo mode'), findsWidgets);
  });
}
