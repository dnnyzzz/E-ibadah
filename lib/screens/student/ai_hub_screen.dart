import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/data_service.dart';
import '../../theme.dart';
import '../../widgets/app_card.dart';
import 'pose_practice_screen.dart';
import 'recitation_practice_screen.dart';

/// Hab untuk dua ciri AI dalam E-Ibadah:
/// 1. Semakan Pergerakan Solat (Pose Estimation - kamera)
/// 2. Semakan Bacaan Doa (Speech-to-Text - mikrofon)
class AiHubScreen extends StatelessWidget {
  const AiHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataService>();
    final practiceAudios = data.practiceAudios();

    return Scaffold(
      appBar: AppBar(title: const Text('Latihan Bersama AI')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Cuba dua ciri AI ini untuk berlatih ibadah dengan lebih '
            'menyeronokkan!',
            style: TextStyle(color: Colors.grey.shade600),
          ),
          const SizedBox(height: 20),
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PosePracticeScreen()),
            ),
            child: AppCard(
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.accessibility_new,
                        color: AppColors.primary, size: 30),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Semakan Pergerakan Solat',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 15)),
                        SizedBox(height: 4),
                        Text(
                          'Guna kamera untuk semak postur berdiri, ruku\' dan sujud.',
                          style: TextStyle(fontSize: 13, color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text('Semakan Bacaan Doa',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(
            'Pilih topik di bawah untuk merakam bacaan anda dan dapatkan skor '
            'daripada AI.',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 10),
          if (practiceAudios.isEmpty)
            const AppCard(
              child: Text(
                'Belum ada bacaan doa direkodkan oleh admin untuk latihan ini.',
              ),
            )
          else
            ...practiceAudios.map((audio) {
              final matchingTopics = data.topics
                  .where((t) => data.audioForTopic(t)?.id == audio.id);
              final topic =
                  matchingTopics.isEmpty ? null : matchingTopics.first;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => RecitationPracticeScreen(
                        title: audio.title,
                        expectedText: audio.transcript,
                        audioPath: audio.fileName,
                      ),
                    ),
                  ),
                  child: AppCard(
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.mic_outlined,
                              color: Color(0xFFB8912B)),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(audio.title,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                              Text(topic?.title ?? audio.title,
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600)),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
