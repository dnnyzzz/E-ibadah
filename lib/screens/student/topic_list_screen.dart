import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/topic.dart';
import '../../services/data_service.dart';
import '../../theme.dart';
import '../../widgets/app_card.dart';
import 'topic_detail_screen.dart';

class TopicListScreen extends StatelessWidget {
  const TopicListScreen({super.key});

  IconData _iconFor(TopicCategory c) {
    switch (c) {
      case TopicCategory.wudhuk:
        return Icons.water_drop_outlined;
      case TopicCategory.solat:
        return Icons.self_improvement_outlined;
      case TopicCategory.doa:
        return Icons.menu_book_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataService>();

    return Scaffold(
      appBar: AppBar(title: const Text('Topik Pembelajaran')),
      body: data.topics.isEmpty
          ? const Center(child: Text('Belum ada topik ditambah oleh guru.'))
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: data.topics.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final t = data.topics[index];
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => TopicDetailScreen(topic: t)),
                  ),
                  child: AppCard(
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child:
                              Icon(_iconFor(t.category), color: AppColors.primary),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(t.title,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(height: 2),
                              Text(t.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 13, color: Colors.grey.shade600)),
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
