import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/quiz.dart';
import '../models/topic_progress.dart';
import '../models/user.dart';

class StudentReportRow {
  final AppUser student;
  final int attemptCount;
  final int quizCount;
  final int openedTopicCount;
  final double averagePercent;
  final DateTime? latestAttempt;

  const StudentReportRow({
    required this.student,
    required this.attemptCount,
    required this.quizCount,
    required this.openedTopicCount,
    required this.averagePercent,
    required this.latestAttempt,
  });
}

class StudentProgressReport {
  final List<StudentReportRow> rows;
  final int attemptCount;
  final double averagePercent;
  final int studentsAttempted;

  const StudentProgressReport({
    required this.rows,
    required this.attemptCount,
    required this.averagePercent,
    required this.studentsAttempted,
  });
}

StudentProgressReport buildStudentProgressReport({
  required List<AppUser> students,
  required List<QuizResult> results,
  required List<TopicProgress> topicProgress,
}) {
  final rows = students.map((student) {
    final studentResults =
        results.where((result) => result.studentId == student.id).toList();
    final averagePercent = studentResults.isEmpty
        ? 0.0
        : studentResults
                .map((result) =>
                    result.total == 0 ? 0.0 : result.score / result.total * 100)
                .reduce((a, b) => a + b) /
            studentResults.length;
    final latestAttempt = studentResults.isEmpty
        ? null
        : studentResults
            .map((result) => result.date)
            .reduce((a, b) => a.isAfter(b) ? a : b);

    return StudentReportRow(
      student: student,
      attemptCount: studentResults.length,
      quizCount: studentResults.map((result) => result.quizId).toSet().length,
      openedTopicCount: topicProgress
          .where((progress) => progress.studentId == student.id)
          .map((progress) => progress.topicId)
          .toSet()
          .length,
      averagePercent: averagePercent,
      latestAttempt: latestAttempt,
    );
  }).toList()
    ..sort((a, b) => a.student.fullName
        .toLowerCase()
        .compareTo(b.student.fullName.toLowerCase()));

  final allResults =
      results.where((result) => students.any((s) => s.id == result.studentId));
  final attemptCount = allResults.length;
  final averagePercent = attemptCount == 0
      ? 0.0
      : allResults
              .map((result) =>
                  result.total == 0 ? 0.0 : result.score / result.total * 100)
              .reduce((a, b) => a + b) /
          attemptCount;

  return StudentProgressReport(
    rows: rows,
    attemptCount: attemptCount,
    averagePercent: averagePercent,
    studentsAttempted: rows.where((row) => row.attemptCount > 0).length,
  );
}

Future<Uint8List> buildProgressReportPdf({
  required String title,
  required StudentProgressReport report,
  required DateTime generatedAt,
}) async {
  final document = pw.Document();
  final dateFormat = DateFormat('d MMM yyyy, HH:mm');

  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(32),
      build: (context) => [
        pw.Text(
          'E-Ibadah',
          style: pw.TextStyle(
            fontSize: 11,
            color: PdfColors.indigo700,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 6),
        pw.Text(title,
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.Text('Dijana: ${dateFormat.format(generatedAt.toLocal())}',
            style: const pw.TextStyle(fontSize: 9)),
        pw.SizedBox(height: 18),
        pw.TableHelper.fromTextArray(
          headerDecoration: const pw.BoxDecoration(color: PdfColors.indigo700),
          headerStyle: pw.TextStyle(
            color: PdfColors.white,
            fontWeight: pw.FontWeight.bold,
            fontSize: 9,
          ),
          cellStyle: const pw.TextStyle(fontSize: 9),
          cellPadding:
              const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          data: [
            ['Ringkasan', 'Nilai'],
            ['Bilangan pelajar', '${report.rows.length}'],
            ['Percubaan kuiz', '${report.attemptCount}'],
            [
              'Purata markah',
              '${report.averagePercent.toStringAsFixed(1)}%',
            ],
            ['Pelajar mencuba kuiz', '${report.studentsAttempted}'],
          ],
        ),
        pw.SizedBox(height: 18),
        pw.Text('Prestasi Pelajar',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        pw.TableHelper.fromTextArray(
          headerDecoration: const pw.BoxDecoration(color: PdfColors.indigo700),
          headerStyle: pw.TextStyle(
            color: PdfColors.white,
            fontWeight: pw.FontWeight.bold,
            fontSize: 8,
          ),
          cellStyle: const pw.TextStyle(fontSize: 8),
          cellPadding:
              const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          data: [
            [
              'Pelajar',
              'Kelas',
              'Percubaan',
              'Kuiz dicuba',
              'Bahan dibuka',
              'Purata markah',
              'Percubaan terakhir',
            ],
            ...report.rows.map((row) => [
                  row.student.fullName,
                  row.student.className ?? 'Tidak ditetapkan',
                  '${row.attemptCount}',
                  '${row.quizCount}',
                  '${row.openedTopicCount}',
                  row.attemptCount == 0
                      ? '-'
                      : '${row.averagePercent.toStringAsFixed(1)}%',
                  row.latestAttempt == null
                      ? '-'
                      : dateFormat.format(row.latestAttempt!.toLocal()),
                ]),
          ],
        ),
      ],
    ),
  );

  return document.save();
}
