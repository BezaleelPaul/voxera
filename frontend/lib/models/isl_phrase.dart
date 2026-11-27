class ISLPhrase {
  final String id;
  final String titleEn;
  final String titleKn;
  final String titleHi;
  final Map<String, String> titles;
  final String category;
  final String description;
  final List<String> gestureSteps;
  final String videoUrl;
  final String thumbnailIcon;
  final List<String> tags;

  ISLPhrase({
    required this.id,
    required this.titleEn,
    required this.titleKn,
    this.titleHi = '',
    this.titles = const {},
    required this.category,
    required this.description,
    this.gestureSteps = const [],
    required this.videoUrl,
    required this.thumbnailIcon,
    required this.tags,
  });

  factory ISLPhrase.fromJson(Map<String, dynamic> json) {
    final rawTitles = json['titles'] as Map<String, dynamic>? ?? {};
    return ISLPhrase(
      id: json['id'] ?? '',
      titleEn: json['title_en'] ?? '',
      titleKn: json['title_kn'] ?? '',
      titleHi: json['title_hi'] ?? '',
      titles: rawTitles.map((k, v) => MapEntry(k, v.toString())),
      category: json['category'] ?? 'General',
      description: json['description'] ?? '',
      gestureSteps: (json['gesture_steps'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      videoUrl: json['video_url'] ?? '',
      thumbnailIcon: json['thumbnail_icon'] ?? 'sign_language',
      tags: (json['tags'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
    );
  }
}
