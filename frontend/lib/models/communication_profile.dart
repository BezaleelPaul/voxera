class CommunicationProfile {
  final String userId;
  final String displayName;
  final String preferredLanguage; // 'kn', 'hi', 'ta', 'te', etc.
  final String preferredDialect;  // e.g. "North Karnataka (Hubli / Dharwad)"
  final String inputMethod;       // 'speech', 'text', 'aac', 'switch'
  final String outputMethod;      // 'speech_and_text', 'text_only', 'aac_visual', 'sign_video'
  final List<String> outputLanguages;
  final double textScale;
  final bool highContrast;
  final int scanningSpeedMs;

  CommunicationProfile({
    required this.userId,
    required this.displayName,
    this.preferredLanguage = 'kn',
    this.preferredDialect = 'Standard Bangalore / Mysore',
    this.inputMethod = 'speech',
    this.outputMethod = 'speech_and_text',
    this.outputLanguages = const ['kn', 'hi', 'ta', 'te'],
    this.textScale = 1.0,
    this.highContrast = false,
    this.scanningSpeedMs = 1500,
  });

  CommunicationProfile copyWith({
    String? userId,
    String? displayName,
    String? preferredLanguage,
    String? preferredDialect,
    String? inputMethod,
    String? outputMethod,
    List<String>? outputLanguages,
    double? textScale,
    bool? highContrast,
    int? scanningSpeedMs,
  }) {
    return CommunicationProfile(
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      preferredDialect: preferredDialect ?? this.preferredDialect,
      inputMethod: inputMethod ?? this.inputMethod,
      outputMethod: outputMethod ?? this.outputMethod,
      outputLanguages: outputLanguages ?? this.outputLanguages,
      textScale: textScale ?? this.textScale,
      highContrast: highContrast ?? this.highContrast,
      scanningSpeedMs: scanningSpeedMs ?? this.scanningSpeedMs,
    );
  }

  Map<String, dynamic> toJson() => {
    'user_id': userId,
    'display_name': displayName,
    'preferred_language': preferredLanguage,
    'preferred_dialect': preferredDialect,
    'input_method': inputMethod,
    'output_method': outputMethod,
    'output_languages': outputLanguages,
    'text_scale': textScale,
    'high_contrast': highContrast,
    'scanning_speed_ms': scanningSpeedMs,
  };

  factory CommunicationProfile.fromJson(Map<String, dynamic> json) {
    final rawLanguages = json['output_languages'];
    final languages = rawLanguages is List
        ? rawLanguages.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : <String>[];
    return CommunicationProfile(
      userId: json['user_id'] ?? '',
      displayName: json['display_name'] ?? 'User',
      preferredLanguage: json['preferred_language'] ?? 'kn',
      preferredDialect: json['preferred_dialect'] ?? 'Standard',
      inputMethod: json['input_method'] ?? 'speech',
      outputMethod: json['output_method'] ?? 'speech_and_text',
      outputLanguages: languages.isEmpty
          ? const ['kn', 'hi', 'ta', 'te']
          : languages,
      textScale: (json['text_scale'] as num?)?.toDouble() ?? 1.0,
      highContrast: json['high_contrast'] ?? false,
      scanningSpeedMs: json['scanning_speed_ms'] ?? 1500,
    );
  }
}
