import 'package:flutter_test/flutter_test.dart';
import 'package:e_ibadah/models/quiz.dart';
import 'package:e_ibadah/models/topic_progress.dart';
import 'package:e_ibadah/models/user.dart';
import 'package:e_ibadah/utils/progress_report.dart';

void main() {
  test('progress report aggregates attempts by student and sorts names', () {
    final students = [
      const AppUser(
        id: 'student-2',
        username: 's2',
        fullName: 'Zara',
        role: UserRole.student,
        className: 'Class B',
      ),
      const AppUser(
        id: 'student-1',
        username: 's1',
        fullName: 'Ali',
        role: UserRole.student,
        className: 'Class A',
      ),
    ];
    final results = [
      QuizResult(
        id: 'result-1',
        studentId: 'student-1',
        quizId: 'quiz-1',
        score: 4,
        total: 5,
        date: DateTime(2026, 1, 1),
      ),
      QuizResult(
        id: 'result-2',
        studentId: 'student-1',
        quizId: 'quiz-1',
        score: 5,
        total: 5,
        date: DateTime(2026, 1, 2),
      ),
      QuizResult(
        id: 'result-3',
        studentId: 'outside-report',
        quizId: 'quiz-2',
        score: 0,
        total: 1,
        date: DateTime(2026, 1, 3),
      ),
    ];

    final report = buildStudentProgressReport(
      students: students,
      results: results,
      topicProgress: [
        TopicProgress(
          studentId: 'student-1',
          topicId: 'topic-1',
          openedAt: DateTime(2026, 1, 1),
        ),
      ],
    );

    expect(report.rows.map((row) => row.student.fullName), ['Ali', 'Zara']);
    expect(report.rows.first.attemptCount, 2);
    expect(report.rows.first.quizCount, 1);
    expect(report.rows.first.openedTopicCount, 1);
    expect(report.rows.first.averagePercent, 90);
    expect(report.rows.first.latestAttempt, DateTime(2026, 1, 2));
    expect(report.attemptCount, 2);
    expect(report.averagePercent, 90);
    expect(report.studentsAttempted, 1);
  });

  test('PDF generator returns a PDF document', () async {
    final report = buildStudentProgressReport(
      students: const [
        AppUser(
          id: 'student-1',
          username: 's1',
          fullName: 'Ali',
          role: UserRole.student,
          className: 'Class A',
        ),
      ],
      results: const [],
      topicProgress: const [],
    );

    final bytes = await buildProgressReportPdf(
      title: 'Laporan Keseluruhan',
      report: report,
      generatedAt: DateTime(2026, 1, 1),
    );

    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });
}
