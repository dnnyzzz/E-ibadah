import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/data_service.dart';
import '../../theme.dart';
import '../../widgets/app_card.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataService>();
    final auth = context.watch<AuthService>();

    if (data.isLoading && !data.loadedOnce) {
      return const Center(child: CircularProgressIndicator());
    }

    final totalResults = data.results.length;
    final avgScore = totalResults == 0
        ? 0.0
        : data.results
                .map((r) => r.total == 0 ? 0 : r.score / r.total)
                .reduce((a, b) => a + b) /
            totalResults *
            100;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Assalamualaikum, ${auth.currentUser?.fullName ?? 'Admin'}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Berikut adalah gambaran keseluruhan Sistem Praktikal Ibadah.',
            style: TextStyle(color: Colors.grey.shade600),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _StatCard(
                icon: Icons.people_outline,
                label: 'Pelajar',
                value: '${auth.students.length}',
                color: AppColors.primary,
              ),
              _StatCard(
                icon: Icons.menu_book_outlined,
                label: 'Topik',
                value: '${data.topics.length}',
                color: Colors.indigo,
              ),
              _StatCard(
                icon: Icons.quiz_outlined,
                label: 'Kuiz',
                value: '${data.quizzes.length}',
                color: Colors.deepOrange,
              ),
              _StatCard(
                icon: Icons.fact_check_outlined,
                label: 'Percubaan Direkod',
                value: '$totalResults',
                color: Colors.teal,
              ),
              _StatCard(
                icon: Icons.percent_outlined,
                label: 'Purata Skor',
                value: '${avgScore.toStringAsFixed(0)}%',
                color: Colors.purple,
              ),
            ],
          ),
          const SizedBox(height: 28),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Percubaan Kuiz Terkini',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 12),
                      if (data.results.isEmpty)
                        Text('Belum ada percubaan.',
                            style: TextStyle(color: Colors.grey.shade500))
                      else
                        ...data.results.take(6).map((r) {
                          final quizMatch =
                              data.quizzes.where((q) => q.id == r.quizId);
                          final quizTitle = quizMatch.isNotEmpty
                              ? quizMatch.first.title
                              : 'Kuiz';
                          final studentMatch = auth.students
                              .where((s) => s.id == r.studentId);
                          final studentName = studentMatch.isNotEmpty
                              ? studentMatch.first.fullName
                              : 'Pelajar';
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const CircleAvatar(
                                child: Icon(Icons.assignment_turned_in)),
                            title: Text('$quizTitle - $studentName'),
                            subtitle: Text(
                                '${r.date.day}/${r.date.month}/${r.date.year}'),
                            trailing: Text('${r.score}/${r.total}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                          );
                        }),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Gambaran Topik',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 12),
                      if (data.topics.isEmpty)
                        Text('Belum ada topik dalam pangkalan data.',
                            style: TextStyle(color: Colors.grey.shade500))
                      else
                        ...data.topics.map((t) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.menu_book_outlined,
                                  color: AppColors.primary),
                              title: Text(t.title),
                              subtitle: Text(
                                  'Video: ${t.videoTitle ?? '-'} | Audio: ${t.audioTitle ?? '-'}'),
                            )),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 210,
      child: AppCard(
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold)),
                Text(label,
                    style: TextStyle(
                        fontSize: 12, color: Colors.grey.shade600)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
