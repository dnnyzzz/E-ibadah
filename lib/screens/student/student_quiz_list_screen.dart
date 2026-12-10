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
                return AppCard(
                  padding: EdgeInsets.zero,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => QuizPlayScreen(quiz: quiz)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFFE9E6FF),
                                  Color(0xFFFFF0D8),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(Icons.sports_esports_rounded,
                                color: AppColors.primary, size: 28),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(quiz.title,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 16)),
                                const SizedBox(height: 4),
                                Text(
                                  '$topicTitle · ${quiz.questions.length} soalan',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'JOM MAIN!',
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.play_circle_fill_rounded,
                              color: AppColors.accent, size: 32),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
