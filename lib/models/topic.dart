enum TopicCategory { wudhuk, solat, doa }

extension TopicCategoryLabel on TopicCategory {
  String get label {
    switch (this) {
      case TopicCategory.wudhuk:
        return 'Wudhuk';
      case TopicCategory.solat:
        return 'Solat';
      case TopicCategory.doa:
        return 'Doa';
    }
  }

  String get value => name;

  static TopicCategory fromValue(String value) {
    return TopicCategory.values.firstWhere(
      (c) => c.name == value,
      orElse: () => TopicCategory.wudhuk,
    );
  }
}

class Topic {
  final String id;
  String title;
  TopicCategory category;
  String description;
  List<String> steps;
  String? videoTitle;
  String? audioTitle;

  Topic({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.steps,
    this.videoTitle,
    this.audioTitle,
  });

  factory Topic.fromMap(Map<String, dynamic> map) {
    return Topic(
      id: map['id'] as String,
      title: map['title'] as String,
      category: TopicCategoryLabel.fromValue(map['category'] as String),
      description: map['description'] as String? ?? '',
      steps: (map['steps'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      videoTitle: map['video_title'] as String?,
      audioTitle: map['audio_title'] as String?,
    );
  }

  Map<String, dynamic> toInsertMap() => {
        'title': title,
        'category': category.value,
        'description': description,
        'steps': steps,
        'video_title': videoTitle,
        'audio_title': audioTitle,
      };
}
