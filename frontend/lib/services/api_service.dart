import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants/app_constants.dart';
import '../models/communication_profile.dart';
import '../models/room_state.dart';
import '../models/canonical_message.dart';
import '../models/isl_phrase.dart';

class ApiService {
  final String baseUrl;
  ApiService({String? baseUrl})
      : baseUrl = baseUrl ?? AppConstants.resolveApiBaseUrl();

  Future<RoomState> createRoom(String name, CommunicationProfile host) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/v1/rooms'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'host_profile': host.toJson(),
      }),
    );
    if (response.statusCode == 200) {
      return RoomState.fromJson(jsonDecode(response.body));
    }
    throw Exception('Failed to create room: ${response.body}');
  }

  Future<List<RoomState>> getRooms() async {
    final response = await http.get(Uri.parse('$baseUrl/api/v1/rooms'));
    if (response.statusCode == 200) {
      final List<dynamic> list = jsonDecode(response.body);
      return list.map((e) => RoomState.fromJson(e)).toList();
    }
    return [];
  }

  Future<RoomState> getRoom(String roomId) async {
    final response = await http.get(Uri.parse('$baseUrl/api/v1/rooms/$roomId'));
    if (response.statusCode == 200) {
      return RoomState.fromJson(jsonDecode(response.body));
    }
    throw Exception('Failed to get room: ${response.body}');
  }

  Future<RoomState> joinRoom(String roomId, CommunicationProfile profile) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/v1/rooms/$roomId/join'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'profile': profile.toJson(),
      }),
    );
    if (response.statusCode == 200) {
      return RoomState.fromJson(jsonDecode(response.body));
    }
    throw Exception('Failed to join room: ${response.body}');
  }

  Future<void> leaveRoom(String roomId, String userId) async {
    try {
      await http.post(Uri.parse('$baseUrl/api/v1/rooms/$roomId/leave/$userId'));
    } catch (_) {
      // Best-effort leave notification
    }
  }

  Future<List<CanonicalMessage>> getMessages(String roomId) async {
    final response = await http.get(Uri.parse('$baseUrl/api/v1/rooms/$roomId/messages'));
    if (response.statusCode == 200) {
      final List<dynamic> list = jsonDecode(response.body);
      return list.map((e) => CanonicalMessage.fromJson(e)).toList();
    }
    return [];
  }

  Future<CanonicalMessage> postMessage({
    required String roomId,
    required String senderId,
    required String rawContent,
    required String sourceLanguage,
    required String sourceModality,
    List<String> aacSymbols = const [],
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/v1/rooms/$roomId/messages'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'room_id': roomId,
        'sender_id': senderId,
        'raw_content': rawContent,
        'source_language': sourceLanguage,
        'source_modality': sourceModality,
        'aac_symbols': aacSymbols,
        'is_confirmed': true,
        'confidence_score': 1.0,
      }),
    );
    if (response.statusCode == 200) {
      return CanonicalMessage.fromJson(jsonDecode(response.body));
    }
    throw Exception('Failed to post message: ${response.body}');
  }

  Future<Map<String, dynamic>> translate({
    required String text,
    required String sourceLang,
    required String targetLang,
    String? targetDialect,
  }) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/api/v1/translate'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'text': text,
            'source_language': sourceLang,
            'target_language': targetLang,
            if (targetDialect != null && targetDialect.isNotEmpty)
              'target_dialect': targetDialect,
          }),
        )
        .timeout(const Duration(seconds: 25));
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to translate: ${response.body}');
  }

  /// Translate one utterance into every selected language in a single request.
  Future<Map<String, dynamic>> translateBatch({
    required String text,
    required String sourceLang,
    required List<String> targetLanguages,
    String? targetDialect,
  }) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/api/v1/translate/batch'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'text': text,
            'source_language': sourceLang,
            'target_languages': targetLanguages,
            if (targetDialect != null && targetDialect.isNotEmpty)
              'target_dialect': targetDialect,
          }),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to translate: ${response.body}');
  }

  Future<Map<String, dynamic>> getModelStatus() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/v1/translate/model-status'),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return {'enabled': false, 'reachable': false};
  }

  Future<List<ISLPhrase>> getISLPhrases({String? query}) async {
    final uri = query != null && query.isNotEmpty
        ? Uri.parse('$baseUrl/api/v1/sign-language/phrases?q=$query')
        : Uri.parse('$baseUrl/api/v1/sign-language/phrases');
    final response = await http.get(uri);
    if (response.statusCode == 200) {
      final List<dynamic> list = jsonDecode(response.body);
      return list.map((e) => ISLPhrase.fromJson(e)).toList();
    }
    return [];
  }

  // Dialect & Model Training APIs
  Future<List<dynamic>> getDialectLanguages() async {
    final response = await http.get(Uri.parse('$baseUrl/api/v1/dialects/languages'));
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return [];
  }

  Future<List<dynamic>> getDialectSamples(String language, {String? dialect}) async {
    String url = '$baseUrl/api/v1/dialects/samples?lang=$language';
    if (dialect != null && dialect.isNotEmpty) {
      url += '&dialect=${Uri.encodeComponent(dialect)}';
    }
    final response = await http.get(Uri.parse(url));
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return [];
  }

  Future<Map<String, dynamic>> contributeDialectSample({
    required String language,
    required String dialect,
    required String dialectPhrase,
    required String standardPhrase,
    String? contributorName,
    String? audioB64,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/v1/dialects/samples'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'language': language,
        'dialect': dialect,
        'dialect_phrase': dialectPhrase,
        'standard_phrase': standardPhrase,
        'contributor_name': contributorName ?? 'Community Contributor',
        'audio_b64': audioB64,
      }),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to contribute sample: ${response.body}');
  }

  Future<Map<String, dynamic>> trainDialectModel({
    required String language,
    required String dialect,
    int epochs = 5,
    double learningRate = 0.0002,
    String baseModel = 'ai4bharat/indicwav2vec-v1',
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/v1/dialects/train'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'language': language,
        'dialect': dialect,
        'epochs': epochs,
        'learning_rate': learningRate,
        'base_model': baseModel,
      }),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to trigger dialect training: ${response.body}');
  }

  Future<CanonicalMessage> confirmMessage({
    required String roomId,
    required String messageId,
    String? correctedText,
    bool confirmed = true,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/v1/rooms/$roomId/messages/$messageId/confirm'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'corrected_text': correctedText,
        'confirmed': confirmed,
      }),
    );
    if (response.statusCode == 200) {
      return CanonicalMessage.fromJson(jsonDecode(response.body));
    }
    throw Exception('Failed to confirm message: ${response.body}');
  }

  Future<Map<String, dynamic>> getOfflinePhrasebook(String langCode) async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/v1/translate/phrasebook/$langCode'),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return {'language': langCode, 'count': 0, 'entries': []};
  }

  Future<CanonicalMessage> triggerEmergencySOS({
    required String roomId,
    required String senderId,
    required String sourceLanguage,
    String emergencyType = 'medical',
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/v1/rooms/$roomId/emergency-sos'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'sender_id': senderId,
        'source_language': sourceLanguage,
        'emergency_type': emergencyType,
      }),
    );
    if (response.statusCode == 200) {
      return CanonicalMessage.fromJson(jsonDecode(response.body));
    }
    throw Exception('Failed to trigger SOS: ${response.body}');
  }

  Future<Map<String, dynamic>> normalizeDialect({
    required String text,
    required String language,
    required String dialect,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/v1/dialects/normalize'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'text': text,
        'language': language,
        'dialect': dialect,
      }),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return {'normalized_text': text, 'applied': false};
  }

  Future<List<Map<String, dynamic>>> getBharatTracks() async {
    final response = await http.get(Uri.parse('$baseUrl/api/v1/voice-flow/tracks'));
    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    return [];
  }

  Future<Map<String, dynamic>> processVoiceFlow({
    required String rawVoiceText,
    required String trackId,
    required String sourceLanguage,
    String targetLanguage = 'en',
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/v1/voice-flow/process'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'raw_voice_text': rawVoiceText,
        'track_id': trackId,
        'source_language': sourceLanguage,
        'target_language': targetLanguage,
      }),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to process voice flow: ${response.body}');
  }

  Future<void> submitTranslationFeedback({
    required String originalText,
    required String detectedLanguage,
    String? manualSourceLanguage,
    required String targetLanguage,
    required String translatedText,
    required bool intended,
  }) async {
    try {
      await http.post(
        Uri.parse('$baseUrl/api/v1/translate/feedback'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'original_text': originalText,
          'detected_language': detectedLanguage,
          'manual_source_language': manualSourceLanguage,
          'target_language': targetLanguage,
          'translated_text': translatedText,
          'intended': intended,
        }),
      );
    } catch (_) {
      // Non-blocking feedback logging
    }
  }
}
