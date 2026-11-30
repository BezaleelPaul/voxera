/// Result of local speech recognition, including the accent/slang normalisation
/// metadata returned by the VOXERA backend.
class SpeechTranscript {
  /// Exactly what the microphone/ASR heard.
  final String rawText;

  /// Canonical phrase the backend matched it to (falls back to [rawText]).
  final String text;

  final String language;
  final String? canonicalKey;
  final double matchScore;
  final double confidence;

  const SpeechTranscript({
    required this.rawText,
    required this.text,
    this.language = 'en',
    this.canonicalKey,
    this.matchScore = 0.0,
    this.confidence = 0.0,
  });

  bool get wasNormalized =>
      text.trim().toLowerCase() != rawText.trim().toLowerCase();

  factory SpeechTranscript.fromJson(Map<String, dynamic> json) {
    final raw = (json['raw_text'] ?? json['text'] ?? '').toString().trim();
    final normalized = (json['normalized_text'] ?? '').toString().trim();
    return SpeechTranscript(
      rawText: raw,
      text: normalized.isNotEmpty ? normalized : raw,
      language: (json['language'] ?? 'en').toString(),
      canonicalKey: json['canonical_key']?.toString(),
      matchScore: (json['match_score'] as num?)?.toDouble() ?? 0.0,
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
