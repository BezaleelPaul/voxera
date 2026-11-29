import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/models/canonical_message.dart';
import 'package:frontend/models/communication_profile.dart';
import 'package:frontend/models/isl_phrase.dart';
import 'package:frontend/services/api_service.dart';
import 'package:frontend/services/offline_phrasebook_service.dart';
import 'package:frontend/services/speech_service.dart';
import 'package:frontend/services/tts_service.dart';

void main() {
  test('AppConstants exposes all 22 Indian languages with dialects', () {
    final langs = AppConstants.indianLanguages;
    expect(langs.length, greaterThanOrEqualTo(22));
    expect(langs.any((l) => l.code == 'kn' && l.dialects.isNotEmpty), isTrue);
    expect(langs.any((l) => l.code == 'hi' && l.dialects.contains('Bhojpuri')), isTrue);
  });

  test('CommunicationProfile serializes preferredDialect cleanly', () {
    final profile = CommunicationProfile(
      userId: 'u1',
      displayName: 'Basava',
      preferredLanguage: 'kn',
      preferredDialect: 'North Karnataka (Hubli / Dharwad / Belagavi)',
      inputMethod: 'speech',
      outputMethod: 'speech_and_text',
    );
    final json = profile.toJson();
    expect(json['preferred_dialect'], 'North Karnataka (Hubli / Dharwad / Belagavi)');

    final decoded = CommunicationProfile.fromJson(json);
    expect(decoded.preferredDialect, profile.preferredDialect);
    expect(decoded.preferredLanguage, 'kn');
  });

  test('CanonicalMessage parses transliteration, confidence, and dialectAdapted', () {
    final msg = CanonicalMessage.fromJson({
      'id': 'm1',
      'room_id': 'r1',
      'sender_id': 'u1',
      'sender_name': 'Ravi',
      'source_language': 'en',
      'source_modality': 'speech',
      'raw_content': 'I need water',
      'timestamp': '2026-11-25T23:55:00Z',
      'confirmation_status': 'confirmed',
      'confidence_score': 0.98,
      'recipient_payloads': {
        'u2': {
          'recipient_id': 'u2',
          'target_language': 'kn',
          'target_modality': 'speech_and_text',
          'translated_text': 'ನನಗ ನೀರ್ ಬೇಕ್ರೀ',
          'transliteration': 'Nanage neeru beku',
          'original_text': 'I need water',
          'audio_tts_text': 'ನನಗ ನೀರ್ ಬೇಕ್ರೀ',
          'aac_symbols': ['water_drop'],
          'sign_language_video_id': 'isl_need_water',
          'needs_clarification': false,
          'confidence': 0.98,
          'dialect_adapted': true,
        }
      }
    });

    final p = msg.recipientPayloads['u2']!;
    expect(p.transliteration, 'Nanage neeru beku');
    expect(p.dialectAdapted, isTrue);
    expect(p.confidence, 0.98);
    expect(p.aacSymbols, contains('water_drop'));
  });

  test('ISLPhrase parses multilingual titles and gestureSteps', () {
    final phrase = ISLPhrase.fromJson({
      'id': 'isl_need_help',
      'title_en': 'I need help',
      'title_kn': 'ನನಗೆ ಸಹಾಯ ಬೇಕು',
      'title_hi': 'मुझे मदद चाहिए',
      'titles': {'en': 'I need help', 'hi': 'मुझे मदद चाहिए'},
      'category': 'Emergency',
      'description': 'Help sign',
      'gesture_steps': ['Step 1', 'Step 2'],
      'video_url': 'assets/isl/need_help.mp4',
      'thumbnail_icon': 'front_hand',
      'tags': ['help'],
    });
    expect(phrase.titleHi, 'मुझे मदद चाहिए');
    expect(phrase.gestureSteps.length, 2);
    expect(phrase.titles['hi'], 'मुझे मदद चाहिए');
  });

  test('OfflinePhrasebookService caches and resolves offline phrases', () async {
    SharedPreferences.setMockInitialValues({
      'voxera_phrasebook_kn': '[{"key":"need_water","english":"I need water","native_text":"ನನಗೆ ನೀರು ಬೇಕು","transliteration":"Nanage neeru beku","aac_symbols":["water_drop"]}]',
    });
    final service = OfflinePhrasebookService(ApiService());
    final found = await service.lookupOffline('I need water', 'kn');
    expect(found, isNotNull);
    expect(found!['native_text'], 'ನನಗೆ ನೀರು ಬೇಕು');
    expect(found['transliteration'], 'Nanage neeru beku');
  });

  test('TtsService and SpeechRecognitionService map all 22 Indian languages', () {
    for (final lang in AppConstants.indianLanguages) {
      expect(TtsService.resolveLocale(lang.code), '${lang.code}-IN');
      expect(SpeechRecognitionService.resolveLocale(lang.code), '${lang.code}_IN');
    }
    expect(TtsService.resolveLocale('en'), 'en-IN');
    expect(SpeechRecognitionService.resolveLocale('en'), 'en_IN');
  });
}
