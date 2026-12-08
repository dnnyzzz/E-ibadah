import 'package:flutter_test/flutter_test.dart';
import 'package:e_ibadah/models/media_items.dart';
import 'package:e_ibadah/models/quiz.dart';
import 'package:e_ibadah/models/topic.dart';
import 'package:e_ibadah/services/data_service.dart';

void main() {
  test('wudhuk topics do not match a solat niat audio', () {
    final data = DataService()
      ..audios = [
        DuaAudio(
          id: 'subuh',
          title: 'Niat Solat Subuh',
          transcript: '',
          fileName: 'subuh.mp3',
        ),
        DuaAudio(
          id: 'wuduk',
          title: 'Niat Wuduk',
          transcript: '',
          fileName: 'wuduk.mp3',
        ),
      ];
    final topic = Topic(
      id: 'wudhuk-topic',
      title: 'Wudhuk',
      category: TopicCategory.wudhuk,
      description: '',
      steps: [],
    );

    expect(data.audioForTopic(topic)?.id, 'wuduk');
  });

  test('practice audio is listed once when multiple topics map to it', () {
    final data = DataService()
      ..audios = [
        DuaAudio(
          id: 'wuduk',
          title: 'wudhuk',
          transcript: 'Bacaan wudhuk',
          fileName: 'wudhuk.mp3',
        ),
      ]
      ..topics = [
        Topic(
          id: 'topic-1',
          title: 'Contoh Interaktif',
          category: TopicCategory.wudhuk,
          description: '',
          steps: [],
        ),
        Topic(
          id: 'topic-2',
          title: 'wudhuk',
          category: TopicCategory.wudhuk,
          description: '',
          steps: [],
        ),
      ];

    expect(data.practiceAudios().map((audio) => audio.id), ['wuduk']);
  });

  test('interactive Wudhuk quiz is mapped to the Wudhuk topic', () {
    final data = DataService()
      ..topics = [
        Topic(
          id: 'wudhuk-topic',
          title: 'Wudhuk',
          category: TopicCategory.wudhuk,
          description: '',
          steps: [],
        ),
        Topic(
          id: 'interactive-topic',
          title: 'Contoh Interaktif',
          category: TopicCategory.wudhuk,
          description: '',
          steps: [],
        ),
      ]
      ..quizzes = [
        Quiz(
          id: 'interactive-quiz',
          title: 'Contoh: Jigsaw & Susun Perkataan',
          topicId: 'interactive-topic',
          questions: [],
        ),
      ];

    data.normalizeWudhukQuizTopics();

    expect(data.quizzes.first.topicId, 'wudhuk-topic');
  });
}
