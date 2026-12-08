class MultimediaItem {
  final String id;
  String title;
  String description;
  String fileName;
  TopicRef topicRef;

  MultimediaItem({
    required this.id,
    required this.title,
    required this.description,
    required this.fileName,
    required this.topicRef,
  });

  factory MultimediaItem.fromMap(Map<String, dynamic> map,
      {required TopicRef topicRef}) {
    return MultimediaItem(
      id: map['id'] as String,
      title: map['title'] as String,
      description: map['description'] as String? ?? '',
      fileName: map['file_name'] as String,
      topicRef: topicRef,
    );
  }
}

class DuaAudio {
  final String id;
  String title;
  String transcript;
  String fileName;

  DuaAudio({
    required this.id,
    required this.title,
    required this.transcript,
    required this.fileName,
  });

  factory DuaAudio.fromMap(Map<String, dynamic> map) {
    return DuaAudio(
      id: map['id'] as String,
      title: map['title'] as String,
      transcript: map['transcript'] as String? ?? '',
      fileName: map['file_name'] as String,
    );
  }
}

class Announcement {
  final String id;
  String title;
  String message;
  final DateTime date;

  Announcement({
    required this.id,
    required this.title,
    required this.message,
    required this.date,
  });

  factory Announcement.fromMap(Map<String, dynamic> map) {
    return Announcement(
      id: map['id'] as String,
      title: map['title'] as String,
      message: map['message'] as String,
      date: DateTime.parse(map['created_at'] as String),
    );
  }
}

/// Rujukan ringkas supaya item multimedia boleh memaparkan topik berkaitan.
class TopicRef {
  final String topicId;
  final String topicTitle;
  const TopicRef(this.topicId, this.topicTitle);
}
