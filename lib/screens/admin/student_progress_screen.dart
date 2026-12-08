import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/topic.dart';
import '../../models/user.dart';
import '../../services/auth_service.dart';
import '../../services/data_service.dart';
import '../../theme.dart';
import '../../widgets/app_card.dart';
import '../../utils/progress_report.dart';
import '../../utils/pdf_export.dart';

enum _ReportScope { overall, className, student }

class StudentProgressScreen extends StatefulWidget {
  const StudentProgressScreen({super.key});

  @override
  State<StudentProgressScreen> createState() => _StudentProgressScreenState();
}

class _StudentProgressScreenState extends State<StudentProgressScreen> {
  _ReportScope _scope = _ReportScope.overall;
  String? _selectedClass;
  String? _selectedStudentId;
  bool _refreshing = false;
  bool _exporting = false;
  bool _reportGenerated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AuthService>().loadStudents();
      context.read<DataService>().loadLearningProgress();
    });
  }

  Future<void> _refresh() async {
    setState(() => _refreshing = true);
    await Future.wait([
      context.read<AuthService>().loadStudents(),
      context.read<DataService>().loadLearningProgress(),
    ]);
    if (mounted) {
      setState(() {
        _refreshing = false;
        _reportGenerated = true;
      });
    }
  }

  Future<void> _exportReport(
      StudentProgressReport report, List<AppUser> students) async {
    setState(() => _exporting = true);
    try {
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final scopeTitle = switch (_scope) {
        _ReportScope.overall => 'Keseluruhan',
        _ReportScope.className => 'Kelas $_selectedClass',
        _ReportScope.student => students.first.fullName,
      };
      final bytes = await buildProgressReportPdf(
        title: 'Laporan Kemajuan - $scopeTitle',
        report: report,
        generatedAt: DateTime.now(),
      );
      final location = await saveReportPdf(
        bytes,
        'laporan_kemajuan_$timestamp.pdf',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF berjaya dijana. $location')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menjana PDF laporan: $error')),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final data = context.watch<DataService>();
    final students = auth.students;
    final classes = students
        .map((student) => student.className?.trim())
        .whereType<String>()
        .where((className) => className.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    final filteredStudents = switch (_scope) {
      _ReportScope.overall => students,
      _ReportScope.className => _selectedClass == null
          ? <AppUser>[]
          : students
              .where((student) => student.className?.trim() == _selectedClass)
              .toList(),
      _ReportScope.student => _selectedStudentId == null
          ? <AppUser>[]
          : students
              .where((student) => student.id == _selectedStudentId)
              .toList(),
    };
    final report = buildStudentProgressReport(
      students: filteredStudents,
      results: data.results,
      topicProgress: data.topicProgress,
    );
    final student =
        filteredStudents.length == 1 ? filteredStudents.first : null;

    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Jana laporan prestasi mengikut pelajar, kelas atau keseluruhan.',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ),
              IconButton(
                onPressed: _refreshing ? null : _refresh,
                tooltip: 'Muat semula',
                icon: _refreshing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
              ),
            ],
          ),
          if (data.errorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              data.errorMessage!,
              style: const TextStyle(color: Colors.red),
            ),
          ],
          if (auth.errorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              auth.errorMessage!,
              style: const TextStyle(color: Colors.red),
            ),
          ],
          const SizedBox(height: 16),
          if (students.isEmpty)
            const Expanded(
              child: Center(child: Text('Belum ada akaun pelajar.')),
            )
          else ...[
            Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 220,
                  child: DropdownButtonFormField<_ReportScope>(
                    initialValue: _scope,
                    decoration: const InputDecoration(
                      labelText: 'Jenis laporan',
                      prefixIcon: Icon(Icons.assessment_outlined),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: _ReportScope.overall,
                        child: Text('Keseluruhan'),
                      ),
                      DropdownMenuItem(
                        value: _ReportScope.className,
                        child: Text('Mengikut kelas'),
                      ),
                      DropdownMenuItem(
                        value: _ReportScope.student,
                        child: Text('Mengikut pelajar'),
                      ),
                    ],
                    onChanged: (scope) {
                      if (scope != null) {
                        setState(() {
                          _scope = scope;
                          _reportGenerated = false;
                        });
                      }
                    },
                  ),
                ),
                if (_scope == _ReportScope.className)
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<String>(
                      key: const ValueKey('report-class-filter'),
                      initialValue: classes.contains(_selectedClass)
                          ? _selectedClass
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Pilih kelas',
                        prefixIcon: Icon(Icons.class_outlined),
                      ),
                      items: classes
                          .map((name) => DropdownMenuItem(
                                value: name,
                                child: Text(name),
                              ))
                          .toList(),
                      onChanged: (value) => setState(() {
                        _selectedClass = value;
                        _reportGenerated = false;
                      }),
                    ),
                  ),
                if (_scope == _ReportScope.student)
                  SizedBox(
                    width: 300,
                    child: DropdownButtonFormField<String>(
                      key: const ValueKey('report-student-filter'),
                      initialValue:
                          students.any((item) => item.id == _selectedStudentId)
                              ? _selectedStudentId
                              : null,
                      decoration: const InputDecoration(
                        labelText: 'Pilih pelajar',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      items: students
                          .map((item) => DropdownMenuItem(
                                value: item.id,
                                child: Text(
                                  item.fullName +
                                      (item.className == null
                                          ? ''
                                          : ' · ${item.className}'),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ))
                          .toList(),
                      onChanged: (id) => setState(() {
                        _selectedStudentId = id;
                        _reportGenerated = false;
                      }),
                    ),
                  ),
                ElevatedButton.icon(
                  onPressed: _canGenerate(classes)
                      ? () => setState(() => _reportGenerated = true)
                      : null,
                  icon: const Icon(Icons.assessment),
                  label: const Text('Jana Laporan'),
                ),
                if (_reportGenerated)
                  OutlinedButton.icon(
                    onPressed: _exporting
                        ? null
                        : () => _exportReport(report, filteredStudents),
                    icon: _exporting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.picture_as_pdf_outlined),
                    label: Text(
                      _exporting ? 'Menjana PDF...' : 'Jana Laporan PDF',
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (!_reportGenerated)
              const Expanded(
                child: Center(child: Text('Pilih skop dan jana laporan.')),
              )
            else if (filteredStudents.isEmpty)
              const Expanded(
                child: Center(child: Text('Tiada pelajar untuk laporan ini.')),
              )
            else ...[
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _ProgressSummary(
                    label: 'Pelajar dalam laporan',
                    value: '${report.rows.length}',
                    icon: Icons.people_outline,
                  ),
                  _ProgressSummary(
                    label: 'Percubaan kuiz',
                    value: '${report.attemptCount}',
                    icon: Icons.quiz_outlined,
                  ),
                  _ProgressSummary(
                    label: 'Purata markah',
                    value: '${report.averagePercent.toStringAsFixed(1)}%',
                    icon: Icons.trending_up,
                  ),
                  _ProgressSummary(
                    label: 'Pelajar mencuba kuiz',
                    value: '${report.studentsAttempted}',
                    icon: Icons.task_alt,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView(
                  children: [
                    ...report.rows.map((row) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _StudentReportCard(row: row),
                        )),
                    if (student != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Butiran kemajuan ${student.fullName}',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      if (data.topics.isEmpty)
                        const Text('Belum ada bahan pembelajaran.')
                      else
                        ...data.topics.map((topic) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _TopicProgressCard(
                                topic: topic,
                                studentId: student.id,
                                data: data,
                              ),
                            )),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  bool _canGenerate(List<String> classes) => switch (_scope) {
        _ReportScope.overall => true,
        _ReportScope.className => classes.contains(_selectedClass),
        _ReportScope.student => _selectedStudentId != null,
      };
}

class _StudentReportCard extends StatelessWidget {
  final StudentReportRow row;

  const _StudentReportCard({required this.row});

  @override
  Widget build(BuildContext context) => AppCard(
        child: Row(
          children: [
            const CircleAvatar(
              backgroundColor: Color(0x1A0F7A5F),
              child: Icon(Icons.person_outline, color: AppColors.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(row.student.fullName,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text('Kelas: ${row.student.className ?? 'Tidak ditetapkan'}'),
                  Text(
                    '${row.attemptCount} percubaan · ${row.quizCount} kuiz · '
                    '${row.openedTopicCount} bahan dibuka'
                    '${row.latestAttempt == null ? '' : ' · terakhir ${DateFormat('d MMM yyyy').format(row.latestAttempt!.toLocal())}'}',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                ],
              ),
            ),
            Text(
              row.attemptCount == 0
                  ? 'Belum ada markah'
                  : '${row.averagePercent.toStringAsFixed(1)}%',
              style: const TextStyle(
                  color: AppColors.primary, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
}

class _TopicProgressCard extends StatelessWidget {
  final Topic topic;
  final String studentId;
  final DataService data;

  const _TopicProgressCard({
    required this.topic,
    required this.studentId,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final topicProgress = data.topicProgress.where(
      (progress) =>
          progress.studentId == studentId && progress.topicId == topic.id,
    );
    final progress = topicProgress.isEmpty ? null : topicProgress.first;
    final quizzes = data.quizzes.where((quiz) => quiz.topicId == topic.id);

    return AppCard(
      padding: EdgeInsets.zero,
      child: ExpansionTile(
        leading: Icon(
          progress == null ? Icons.menu_book_outlined : Icons.menu_book,
          color: progress == null ? Colors.grey : AppColors.primary,
        ),
        title: Text(topic.title),
        subtitle: Text(
          progress == null
              ? 'Bahan belum dibuka'
              : 'Bahan dibuka · ${DateFormat('d MMM yyyy, HH:mm').format(progress.openedAt.toLocal())}',
        ),
        children: [
          if (quizzes.isEmpty)
            const ListTile(
              leading: Icon(Icons.quiz_outlined, color: Colors.grey),
              title: Text('Tiada kuiz untuk topik ini'),
            )
          else
            ...quizzes.map((quiz) {
              final attempts = data.results
                  .where((result) =>
                      result.studentId == studentId && result.quizId == quiz.id)
                  .toList()
                ..sort((a, b) => b.date.compareTo(a.date));
              final latest = attempts.isEmpty ? null : attempts.first;
              return ListTile(
                leading: Icon(
                  latest == null
                      ? Icons.radio_button_unchecked
                      : Icons.check_circle_outline,
                  color: latest == null ? Colors.grey : AppColors.primary,
                ),
                title: Text(quiz.title),
                subtitle: Text(
                  latest == null
                      ? 'Belum diselesaikan'
                      : '${attempts.length} percubaan · terakhir ${DateFormat('d MMM yyyy, HH:mm').format(latest.date.toLocal())}',
                ),
                trailing: latest == null
                    ? null
                    : Text(
                        '${latest.score}/${latest.total}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
              );
            }),
        ],
      ),
    );
  }
}

class _ProgressSummary extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _ProgressSummary({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: AppCard(
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                Text(label, style: TextStyle(color: Colors.grey.shade600)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
