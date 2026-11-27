class RecipientPayload {
  final String recipientId;
  final String targetLanguage;
  final String targetModality;
  final String translatedText;
  final String transliteration;
  final String originalText;
  final String audioTtsText;
  final List<String> aacSymbols;
  final String? signLanguageVideoId;
  final bool needsClarification;
  final double confidence;
  final bool dialectAdapted;

  RecipientPayload({
    required this.recipientId,
    required this.targetLanguage,
    required this.targetModality,
    required this.translatedText,
    this.transliteration = '',
    required this.originalText,
    required this.audioTtsText,
    required this.aacSymbols,
    this.signLanguageVideoId,
    this.needsClarification = false,
    this.confidence = 1.0,
    this.dialectAdapted = false,
  });

  factory RecipientPayload.fromJson(Map<String, dynamic> json) {
    return RecipientPayload(
      recipientId: json['recipient_id'] ?? '',
      targetLanguage: json['target_language'] ?? 'en',
      targetModality: json['target_modality'] ?? 'speech_and_text',
      translatedText: json['translated_text'] ?? '',
      transliteration: json['transliteration'] ?? '',
      originalText: json['original_text'] ?? '',
      audioTtsText: json['audio_tts_text'] ?? '',
      aacSymbols: (json['aac_symbols'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      signLanguageVideoId: json['sign_language_video_id'],
      needsClarification: json['needs_clarification'] ?? false,
      confidence: (json['confidence'] as num?)?.toDouble() ?? 1.0,
      dialectAdapted: json['dialect_adapted'] ?? false,
    );
  }
}

class CanonicalMessage {
  final String id;
  final String roomId;
  final String senderId;
  final String senderName;
  final String sourceLanguage;
  final String sourceModality;
  final String rawContent;
  final String timestamp;
  final String confirmationStatus;
  final double confidenceScore;
  final Map<String, RecipientPayload> recipientPayloads;

  CanonicalMessage({
    required this.id,
    required this.roomId,
    required this.senderId,
    required this.senderName,
    required this.sourceLanguage,
    required this.sourceModality,
    required this.rawContent,
    required this.timestamp,
    required this.confirmationStatus,
    required this.confidenceScore,
    required this.recipientPayloads,
  });

  factory CanonicalMessage.fromJson(Map<String, dynamic> json) {
    final rawPayloads = json['recipient_payloads'] as Map<String, dynamic>? ?? {};
    final mappedPayloads = <String, RecipientPayload>{};
    rawPayloads.forEach((k, v) {
      mappedPayloads[k] = RecipientPayload.fromJson(v as Map<String, dynamic>);
    });

    return CanonicalMessage(
      id: json['id'] ?? '',
      roomId: json['room_id'] ?? '',
      senderId: json['sender_id'] ?? '',
      senderName: json['sender_name'] ?? 'Participant',
      sourceLanguage: json['source_language'] ?? 'en',
      sourceModality: json['source_modality'] ?? 'text',
      rawContent: json['raw_content'] ?? '',
      timestamp: json['timestamp'] ?? '',
      confirmationStatus: json['confirmation_status'] ?? 'confirmed',
      confidenceScore: (json['confidence_score'] as num?)?.toDouble() ?? 1.0,
      recipientPayloads: mappedPayloads,
    );
  }
}
