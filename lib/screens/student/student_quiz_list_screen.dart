import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/data_service.dart';
import '../../theme.dart';
import '../../widgets/app_card.dart';
import 'quiz_play_screen.dart';

class StudentQuizListScreen extends StatelessWidget {
  const StudentQuizListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataService>();

    return Scaffold(
      appBar: AppBar(title: const Text('Kuiz')),
      body: data.quizzes.isEmpty
          ? const Center(child: Text('Belum ada kuiz tersedia.'))
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: data.quizzes.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final quiz = data.quizzes[index];
                final topicMatch =
                    data.topics.where((t) => t.id == quiz.topicId);
                final topicTitle =
                    topicMatch.isNotEmpty ? topicMatch.first.title : 'Topik';
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => QuizPlayScreen(quiz: quiz)),
                  ),
                  child: AppCard(
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.quiz_outlined,
                              color: AppColors.primary),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(quiz.title,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                              Text(
                                  '$topicTitle · ${quiz.questions.length} soalan',
                                  style: TextStyle(
                                      fontSize: 12, color: Colors.grey.shade600)),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
