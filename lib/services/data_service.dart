import 'package:flutter/foundation.dart';
import '../models/topic.dart';
import '../models/quiz.dart';
import '../models/media_items.dart';
import '../models/topic_progress.dart';
import '../supabase_config.dart';

/// Lapisan data yang bercakap terus dengan Supabase (PostgreSQL). Setiap
/// skrin hanya berinteraksi dengan servis ini - tiada data contoh (demo)
/// digunakan; semuanya dibaca/ditulis daripada pangkalan data sebenar.
class DataService extends ChangeNotifier {
  bool isLoading = false;
  String? errorMessage;

  List<Topic> topics = [];
  List<MultimediaItem> multimedia = [];
  List<DuaAudio> audios = [];
  List<Quiz> quizzes = [];
  List<Announcement> announcements = [];
  List<QuizResult> results = [];
  List<TopicProgress> topicProgress = [];

  bool _loadedOnce = false;
  bool get loadedOnce => _loadedOnce;

  DuaAudio? audioForTopic(Topic topic) {
    final explicitTitle = topic.audioTitle?.trim().toLowerCase();
    if (explicitTitle != null && explicitTitle.isNotEmpty) {
      for (final audio in audios) {
        if (audio.title.trim().toLowerCase() == explicitTitle) return audio;
      }
    }

    final topicTitle = topic.title.trim().toLowerCase();
    if (topicTitle.isEmpty) return null;
    for (final audio in audios) {
      final audioTitle = audio.title.trim().toLowerCase();
      if (audioTitle.isEmpty) continue;
      if (topic.category == TopicCategory.wudhuk) {
        if (audioTitle.contains('wudhu') ||
            audioTitle.contains('wuduk') ||
            audioTitle.contains('wudhuk')) {
          return audio;
        }
        continue;
      }

      if (audioTitle.contains(topicTitle) || topicTitle.contains(audioTitle)) {
        return audio;
      }
    }

    return null;
  }

  List<DuaAudio> practiceAudios() {
    final seenAudioIds = <String>{};
    final result = <DuaAudio>[];

    for (final topic in topics) {
      final audio = audioForTopic(topic);
      if (audio != null && seenAudioIds.add(audio.id)) {
        result.add(audio);
      }
    }

    return result;
  }

  void normalizeWudhukQuizTopics() {
    final wudhukTopics = topics
        .where((topic) => topic.category == TopicCategory.wudhuk)
        .toList();
    if (wudhukTopics.isEmpty) return;

    final canonicalWudhukTopic = wudhukTopics.firstWhere(
      (topic) {
        final title = topic.title.trim().toLowerCase();
        return title == 'wudhuk' || title == 'wuduk' || title == 'wudhu';
      },
      orElse: () => wudhukTopics.first,
    );

    for (final quiz in quizzes) {
      final sourceTopic =
          topics.where((topic) => topic.id == quiz.topicId).firstOrNull;
      if (sourceTopic?.category == TopicCategory.wudhuk &&
          sourceTopic?.id != canonicalWudhukTopic.id) {
        quiz.topicId = canonicalWudhukTopic.id;
      }
    }
  }

  List<QuizResult> resultsForStudent(String studentId) =>
      results.where((r) => r.studentId == studentId).toList()
        ..sort((a, b) => b.date.compareTo(a.date));

  // ---------------------------------------------------------------------
  // Memuatkan semua data daripada Supabase
  // ---------------------------------------------------------------------
  Future<void> loadAll() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _loadTopics();
      await Future.wait([
        _loadMultimedia(),
        _loadAudios(),
        _loadQuizzes(),
        _loadAnnouncements(),
        _loadResults(),
        _loadTopicProgress(),
      ]);
      _loadedOnce = true;
    } catch (e) {
      errorMessage = 'Gagal memuatkan data: $e';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadTopics() async {
    final rows = await supabase.from('topics').select().order('created_at');
    topics = rows.map((r) => Topic.fromMap(r)).toList();
  }

  Future<void> _loadMultimedia() async {
    final rows = await supabase.from('multimedia').select().order('created_at');
    multimedia = rows.map((r) {
      final map = r;
      final topic = topics.where((t) => t.id == map['topic_id']);
      final ref = topic.isNotEmpty
          ? TopicRef(topic.first.id, topic.first.title)
          : const TopicRef('', 'Tiada topik');
      return MultimediaItem.fromMap(map, topicRef: ref);
    }).toList();
  }

  Future<void> _loadAudios() async {
    final rows = await supabase.from('audios').select().order('created_at');
    audios = rows.map((r) => DuaAudio.fromMap(r)).toList();
  }

  Future<void> _loadQuizzes() async {
    final quizRows =
        await supabase.from('quizzes').select().order('created_at');
    final questionRows =
        await supabase.from('quiz_questions').select().order('position');

    quizzes = quizRows.map((qr) {
      final qMap = qr;
      final questions = questionRows
          .where((qq) => (qq)['quiz_id'] == qMap['id'])
          .map((qq) => QuizQuestion.fromMap(qq))
          .toList();
      return Quiz.fromMap(qMap, questions: questions);
    }).toList();
    normalizeWudhukQuizTopics();
  }

  Future<void> _loadAnnouncements() async {
    final rows = await supabase
        .from('announcements')
        .select()
        .order('created_at', ascending: false);
    announcements = rows.map((r) => Announcement.fromMap(r)).toList();
  }

  Future<void> _loadResults() async {
    final rows = await supabase
        .from('quiz_results')
        .select()
        .order('created_at', ascending: false);
    results = rows.map((r) => QuizResult.fromMap(r)).toList();
  }

  Future<void> _loadTopicProgress() async {
    final rows = await supabase.from('topic_progress').select();
    topicProgress = rows.map((r) => TopicProgress.fromMap(r)).toList();
  }

  Future<void> loadLearningProgress() async {
    try {
      await Future.wait([_loadResults(), _loadTopicProgress()]);
      errorMessage = null;
      notifyListeners();
    } catch (e) {
      errorMessage = 'Gagal memuatkan kemajuan pelajar: $e';
      notifyListeners();
    }
  }

  Future<void> recordTopicOpened(String studentId, String topicId) async {
    try {
      final openedAt = DateTime.now().toUtc();
      await supabase.from('topic_progress').upsert(
        {
          'student_id': studentId,
          'topic_id': topicId,
          'opened_at': openedAt.toIso8601String(),
        },
        onConflict: 'student_id,topic_id',
      );
      topicProgress.removeWhere(
        (progress) =>
            progress.studentId == studentId && progress.topicId == topicId,
      );
      topicProgress.add(TopicProgress(
        studentId: studentId,
        topicId: topicId,
        openedAt: openedAt,
      ));
      notifyListeners();
    } catch (e) {
      errorMessage = 'Gagal merekodkan bahan yang dibuka: $e';
      notifyListeners();
      rethrow;
    }
  }

  // ---------------------------------------------------------------------
  // Keputusan kuiz
  // ---------------------------------------------------------------------
  Future<void> recordResult(
      String studentId, String quizId, int score, int total) async {
    try {
      await supabase.from('quiz_results').insert({
        'student_id': studentId,
        'quiz_id': quizId,
        'score': score,
        'total': total,
      });
      await _loadResults();
      notifyListeners();
    } catch (e) {
      errorMessage = 'Gagal menyimpan keputusan: $e';
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------
  // Admin: Urus topik
  // ---------------------------------------------------------------------
  Future<bool> addTopic(Topic topic) async {
    try {
      await supabase.from('topics').insert(topic.toInsertMap());
      await _loadTopics();
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = 'Gagal mencipta topik: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateTopic(String id, Topic topic) async {
    try {
      await supabase.from('topics').update(topic.toInsertMap()).eq('id', id);
      await _loadTopics();
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = 'Gagal mengemas kini topik: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteTopic(String id) async {
    try {
      await supabase.from('topics').delete().eq('id', id);
      topics.removeWhere((t) => t.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage =
          'Gagal memadam topik (pastikan tiada kuiz/multimedia berkaitan): $e';
      notifyListeners();
      return false;
    }
  }

  // ---------------------------------------------------------------------
  // Admin: Urus kuiz
  // ---------------------------------------------------------------------
  Future<bool> addQuiz(
      String title, String topicId, List<QuizQuestion> questions) async {
    try {
      final inserted = await supabase
          .from('quizzes')
          .insert({'title': title, 'topic_id': topicId})
          .select()
          .single();
      final quizId = inserted['id'] as String;

      await _insertQuestions(quizId, questions);
      await _loadQuizzes();
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = 'Gagal mencipta kuiz: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateQuiz(String quizId, String title, String topicId,
      List<QuizQuestion> questions) async {
    try {
      await supabase
          .from('quizzes')
          .update({'title': title, 'topic_id': topicId}).eq('id', quizId);

      await supabase.from('quiz_questions').delete().eq('quiz_id', quizId);
      await _insertQuestions(quizId, questions);

      await _loadQuizzes();
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = 'Gagal mengemas kini kuiz: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> _insertQuestions(
      String quizId, List<QuizQuestion> questions) async {
    if (questions.isEmpty) return;
    final rows = <Map<String, dynamic>>[];
    for (int i = 0; i < questions.length; i++) {
      rows.add({
        'quiz_id': quizId,
        'question': questions[i].question,
        'question_image_path': questions[i].questionImagePath,
        'question_type': switch (questions[i].type) {
          QuizQuestionType.multipleChoice => 'multiple_choice',
          QuizQuestionType.dragDrop => 'drag_drop',
          QuizQuestionType.jigsaw => 'jigsaw',
        },
        'correct_answer': questions[i].correctAnswer,
        'options': questions[i].options,
        'option_image_paths': questions[i].optionImagePaths,
        'correct_index': questions[i].correctIndex,
        'position': i,
      });
    }
    await supabase.from('quiz_questions').insert(rows);
  }

  Future<bool> deleteQuiz(String id) async {
    try {
      await supabase.from('quizzes').delete().eq('id', id);
      quizzes.removeWhere((q) => q.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = 'Gagal memadam kuiz: $e';
      notifyListeners();
      return false;
    }
  }

  // ---------------------------------------------------------------------
  // Admin: Urus multimedia
  // ---------------------------------------------------------------------
  Future<bool> addMultimedia({
    required String title,
    required String description,
    required String fileName,
    required String topicId,
  }) async {
    try {
      await supabase.from('multimedia').insert({
        'title': title,
        'description': description,
        'file_name': fileName,
        'topic_id': topicId,
      });
      await supabase
          .from('topics')
          .update({'video_title': title}).eq('id', topicId);
      await _loadTopics();
      await _loadMultimedia();
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = 'Gagal memuat naik multimedia: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteMultimedia(String id) async {
    try {
      await supabase.from('multimedia').delete().eq('id', id);
      multimedia.removeWhere((m) => m.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = 'Gagal memadam multimedia: $e';
      notifyListeners();
      return false;
    }
  }

  // ---------------------------------------------------------------------
  // Admin: Urus audio
  // ---------------------------------------------------------------------
  Future<bool> addAudio({
    required String title,
    required String transcript,
    required String fileName,
  }) async {
    try {
      await supabase.from('audios').insert({
        'title': title,
        'transcript': transcript,
        'file_name': fileName,
      });
      await _loadAudios();
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = 'Gagal memuat naik audio: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteAudio(String id) async {
    try {
      await supabase.from('audios').delete().eq('id', id);
      audios.removeWhere((a) => a.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = 'Gagal memadam audio: $e';
      notifyListeners();
      return false;
    }
  }

  // ---------------------------------------------------------------------
  // Admin: Pengumuman
  // ---------------------------------------------------------------------
  Future<bool> addAnnouncement(String title, String message) async {
    try {
      await supabase
          .from('announcements')
          .insert({'title': title, 'message': message});
      await _loadAnnouncements();
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = 'Gagal menyiarkan pengumuman: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteAnnouncement(String id) async {
    try {
      await supabase.from('announcements').delete().eq('id', id);
      announcements.removeWhere((a) => a.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = 'Gagal memadam pengumuman: $e';
      notifyListeners();
      return false;
    }
  }
}
