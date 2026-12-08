enum QuizQuestionType {
  multipleChoice,
  dragDrop,
  jigsaw,
}

class QuizQuestion {
  final String? id;
  String question;
  String? questionImagePath;
  QuizQuestionType type;
  String correctAnswer;
  List<String> options;
  List<String> optionImagePaths;
  int correctIndex;

  QuizQuestion({
    this.id,
    required this.question,
    this.questionImagePath,
    this.type = QuizQuestionType.multipleChoice,
    this.correctAnswer = '',
    required this.options,
    List<String> optionImagePaths = const [],
    required this.correctIndex,
  }) : optionImagePaths = _fitOptionImages(optionImagePaths, options.length);

  factory QuizQuestion.fromMap(Map<String, dynamic> map) {
    final options =
        (map['options'] as List<dynamic>).map((e) => e.toString()).toList();
    final optionImagePaths =
        (map['option_image_paths'] as List<dynamic>? ?? const [])
            .map((e) => e?.toString() ?? '')
            .toList();
    final questionType = switch (map['question_type'] as String?) {
      'drag_drop' => QuizQuestionType.dragDrop,
      'jigsaw' => QuizQuestionType.jigsaw,
      _ => QuizQuestionType.multipleChoice,
    };
    return QuizQuestion(
      id: map['id'] as String?,
      question: map['question'] as String,
      questionImagePath: map['question_image_path'] as String?,
      type: questionType,
      correctAnswer: map['correct_answer'] as String? ?? '',
      options: options,
      optionImagePaths: optionImagePaths,
      correctIndex: map['correct_index'] as int,
    );
  }

  static List<String> _fitOptionImages(List<String> paths, int optionCount) {
    return List.generate(
      optionCount,
      (index) => index < paths.length ? paths[index] : '',
    );
  }
}

class Quiz {
  final String id;
  String title;
  String topicId;
  List<QuizQuestion> questions;

  Quiz({
    required this.id,
    required this.title,
    required this.topicId,
    required this.questions,
  });

  factory Quiz.fromMap(Map<String, dynamic> map,
      {List<QuizQuestion> questions = const []}) {
    return Quiz(
      id: map['id'] as String,
      title: map['title'] as String,
      topicId: map['topic_id'] as String,
      questions: questions,
    );
  }
}

class QuizResult {
  final String id;
  final String studentId;
  final String quizId;
  final int score;
  final int total;
  final DateTime date;

  QuizResult({
    required this.id,
    required this.studentId,
    required this.quizId,
    required this.score,
    required this.total,
    required this.date,
  });

  factory QuizResult.fromMap(Map<String, dynamic> map) {
    return QuizResult(
      id: map['id'] as String,
      studentId: map['student_id'] as String,
      quizId: map['quiz_id'] as String,
      score: map['score'] as int,
      total: map['total'] as int,
      date: DateTime.parse(map['created_at'] as String),
    );
  }
}
