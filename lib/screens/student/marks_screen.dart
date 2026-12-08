import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/data_service.dart';
import '../../theme.dart';
import '../../widgets/app_card.dart';

class MarksScreen extends StatelessWidget {
  const MarksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final data = context.watch<DataService>();
    final user = auth.currentUser;
    final results = user == null ? [] : data.resultsForStudent(user.id);

    return Scaffold(
      appBar: AppBar(title: const Text('Markah Saya')),
      body: results.isEmpty
          ? Center(
              child: Text('Belum ada kuiz diambil.',
                  style: TextStyle(color: Colors.grey.shade600)),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: results.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final r = results[index];
                final quizMatch = data.quizzes.where((q) => q.id == r.quizId);
                final quizTitle =
                    quizMatch.isNotEmpty ? quizMatch.first.title : 'Kuiz';
                final pct =
                    r.total == 0 ? 0 : (r.score / r.total * 100).round();
                return AppCard(
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: pct >= 60
                            ? AppColors.primary.withOpacity(0.15)
                            : Colors.red.withOpacity(0.1),
                        child: Text('$pct%',
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: pct >= 60
                                    ? AppColors.primary
                                    : Colors.redAccent)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(quizTitle,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            Text(
                                '${r.date.day}/${r.date.month}/${r.date.year}',
                                style: TextStyle(
                                    fontSize: 12, color: Colors.grey.shade500)),
                          ],
                        ),
                      ),
                      Text('${r.score}/${r.total}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
