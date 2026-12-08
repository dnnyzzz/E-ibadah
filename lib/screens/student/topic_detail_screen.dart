import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/quiz.dart';
import '../../models/topic.dart';
import '../../services/auth_service.dart';
import '../../services/data_service.dart';
import '../../supabase_config.dart';
import '../../theme.dart';
import '../../widgets/app_card.dart';
import '../../widgets/multimedia_video_player.dart';
import 'quiz_play_screen.dart';
import 'pose_practice_screen.dart';
import 'recitation_practice_screen.dart';

/// Pelajar boleh menonton animasi/video, mendengar bacaan doa, membaca
/// panduan langkah demi langkah, mengambil kuiz, dan berlatih dengan dua
/// ciri AI (semakan pergerakan solat & semakan bacaan doa) untuk topik ini.
class TopicDetailScreen extends StatefulWidget {
  final Topic topic;
  const TopicDetailScreen({super.key, required this.topic});

  @override
  State<TopicDetailScreen> createState() => _TopicDetailScreenState();
}

class _TopicDetailScreenState extends State<TopicDetailScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  late final StreamSubscription<void> _audioCompleteSubscription;
  bool _isPlayingAudio = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final studentId = context.read<AuthService>().currentUser?.id;
      if (studentId != null) {
        unawaited(_recordTopicOpened(studentId));
      }
    });
    _audioCompleteSubscription = _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _isPlayingAudio = false);
    });
  }

  Future<void> _recordTopicOpened(String studentId) async {
    try {
      await context
          .read<DataService>()
          .recordTopicOpened(studentId, widget.topic.id);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal merekodkan kemajuan: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _audioCompleteSubscription.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _playAudio(DataService data) async {
    final audio = data.audioForTopic(widget.topic);
    if (audio == null || audio.fileName.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tiada fail audio untuk topik ini.')),
        );
      }
      return;
    }

    try {
      setState(() => _isPlayingAudio = true);
      final url = supabase.storage.from('audios').getPublicUrl(audio.fileName);
      await _audioPlayer.play(UrlSource(url));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memainkan audio: $e')),
        );
        setState(() => _isPlayingAudio = false);
      }
    }
  }

  Future<void> _stopAudio() async {
    await _audioPlayer.stop();
    if (mounted) setState(() => _isPlayingAudio = false);
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataService>();
    final List<Quiz> quiz = data.topics.isEmpty
        ? []
        : data.quizzes.where((q) => q.topicId == widget.topic.id).toList();
    final videos = data.multimedia
        .where((item) => item.topicRef.topicId == widget.topic.id)
        .toList();
    final matchedAudio = data.audioForTopic(widget.topic);
    final audioTitle = matchedAudio?.title;

    return Scaffold(
      appBar: AppBar(title: Text(widget.topic.title)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(widget.topic.description, style: const TextStyle(fontSize: 15)),
          const SizedBox(height: 20),
          if (videos.isNotEmpty) ...[
            const Text('Tonton',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            for (final video in videos)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: MultimediaVideoPlayer(
                  item: video,
                  videoUrl: supabase.storage
                      .from('multimedia')
                      .getPublicUrl(video.fileName),
                ),
              ),
            const SizedBox(height: 8),
          ],
          if (audioTitle != null) ...[
            const Text('Dengar',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _isPlayingAudio ? _stopAudio : () => _playAudio(data),
              child: AppCard(
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _isPlayingAudio ? Icons.stop : Icons.play_arrow,
                        color: const Color(0xFFB8912B),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(audioTitle,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600)),
                          Text(
                            _isPlayingAudio
                                ? 'Klik untuk berhenti'
                                : 'Ketik untuk main bacaan',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey.shade500),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
          const Text('Panduan Langkah demi Langkah',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          AppCard(
            child: Column(
              children: [
                for (int i = 0; i < widget.topic.steps.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundColor: AppColors.primary,
                          child: Text('${i + 1}',
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.white)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text(widget.topic.steps[i])),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text('Latihan Bersama AI',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          if (widget.topic.category == TopicCategory.solat)
            _AiActionCard(
              icon: Icons.accessibility_new,
              title: 'Semak Pergerakan Solat',
              subtitle: 'Guna kamera untuk semak postur anda.',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PosePracticeScreen()),
              ),
            ),
          if (audioTitle != null) ...[
            const SizedBox(height: 10),
            _AiActionCard(
              icon: Icons.mic_outlined,
              title: 'Semak Bacaan Doa',
              subtitle: 'Rakam suara anda dan dapatkan skor daripada AI.',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => RecitationPracticeScreen(
                    title: audioTitle,
                    expectedText: matchedAudio?.transcript ?? '',
                    audioPath: matchedAudio?.fileName,
                  ),
                ),
              ),
            ),
          ],
          if (quiz.isNotEmpty) ...[
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.quiz_outlined),
                label: const Text('Ambil Kuiz untuk Topik Ini'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) => QuizPlayScreen(quiz: quiz.first)),
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _AiActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _AiActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AppCard(
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(subtitle,
                      style:
                          TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}
