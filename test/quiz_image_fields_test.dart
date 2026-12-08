import 'package:flutter_test/flutter_test.dart';
import 'package:e_ibadah/models/quiz.dart';

void main() {
  test('quiz question maps prompt and answer images by option index', () {
    final question = QuizQuestion.fromMap({
      'id': 'question-1',
      'question': 'Which image is correct?',
      'question_image_path': 'quiz/question.png',
      'options': ['First', 'Second'],
      'option_image_paths': ['quiz/first.png', ''],
      'correct_index': 0,
    });

    expect(question.questionImagePath, 'quiz/question.png');
    expect(question.optionImagePaths, ['quiz/first.png', '']);
  });

  test('quiz question without image fields gets empty option image paths', () {
    final question = QuizQuestion.fromMap({
      'id': 'question-2',
      'question': 'Legacy question',
      'options': ['First', 'Second'],
      'correct_index': 1,
    });

    expect(question.questionImagePath, isNull);
    expect(question.optionImagePaths, ['', '']);
  });

  test('quiz question reads interactive type and correct answer', () {
    final question = QuizQuestion.fromMap({
      'id': 'question-3',
      'question': 'Susun huruf',
      'question_type': 'jigsaw',
      'correct_answer': 'wuduk',
      'options': [],
      'correct_index': 0,
    });

    expect(question.type, QuizQuestionType.jigsaw);
    expect(question.correctAnswer, 'wuduk');
  });
}
