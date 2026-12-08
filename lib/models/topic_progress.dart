class TopicProgress {
  final String studentId;
  final String topicId;
  final DateTime openedAt;

  const TopicProgress({
    required this.studentId,
    required this.topicId,
    required this.openedAt,
  });

  factory TopicProgress.fromMap(Map<String, dynamic> map) {
    return TopicProgress(
      studentId: map['student_id'] as String,
      topicId: map['topic_id'] as String,
      openedAt: DateTime.parse(map['opened_at'] as String),
    );
  }
}
