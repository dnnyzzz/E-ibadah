import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/media_items.dart';
import '../../services/data_service.dart';
import '../../supabase_config.dart';
import '../../theme.dart';
import '../../widgets/app_card.dart';

/// Admin boleh muat naik/padam audio bacaan doa.
class ManageAudioScreen extends StatefulWidget {
  const ManageAudioScreen({super.key});

  @override
  State<ManageAudioScreen> createState() => _ManageAudioScreenState();
}

class _ManageAudioScreenState extends State<ManageAudioScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  late final StreamSubscription<void> _audioCompleteSubscription;
  String? _playingAudioId;

  @override
  void initState() {
    super.initState();
    _audioCompleteSubscription = _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingAudioId = null);
    });
  }

  @override
  void dispose() {
    _audioCompleteSubscription.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _toggleAudio(DuaAudio audio) async {
    if (_playingAudioId == audio.id) {
      await _audioPlayer.stop();
      if (mounted) setState(() => _playingAudioId = null);
      return;
    }

    try {
      await _audioPlayer.stop();
      if (!mounted) return;
      setState(() => _playingAudioId = audio.id);
      final url = supabase.storage.from('audios').getPublicUrl(audio.fileName);
      await _audioPlayer.play(UrlSource(url));
    } catch (e) {
      if (!mounted) return;
      setState(() => _playingAudioId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memainkan audio: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataService>();

    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${data.audios.length} fail audio',
                  style: TextStyle(color: Colors.grey.shade600)),
              ElevatedButton.icon(
                onPressed: () => showDialog(
                    context: context, builder: (_) => const _AudioDialog()),
                icon: const Icon(Icons.add),
                label: const Text('Muat Naik Audio'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: data.audios.isEmpty
                ? const Center(child: Text('Belum ada audio dimuat naik.'))
                : ListView.separated(
                    itemCount: data.audios.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final audio = data.audios[index];
                      return AppCard(
                        child: Row(
                          children: [
                            const CircleAvatar(
                              backgroundColor: Color(0x1AD4AF37),
                              child: Icon(Icons.audiotrack_outlined,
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
                                  Text(audio.fileName,
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade500)),
                                  const SizedBox(height: 4),
                                  Text(audio.transcript,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 13)),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: _playingAudioId == audio.id
                                  ? 'Hentikan audio'
                                  : 'Dengar audio',
                              icon: Icon(
                                _playingAudioId == audio.id
                                    ? Icons.stop_circle_outlined
                                    : Icons.play_circle_outline,
                                color: AppColors.primary,
                              ),
                              onPressed: () => _toggleAudio(audio),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.redAccent),
                              onPressed: () => context
                                  .read<DataService>()
                                  .deleteAudio(audio.id),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _AudioDialog extends StatefulWidget {
  const _AudioDialog();

  @override
  State<_AudioDialog> createState() => _AudioDialogState();
}

class _AudioDialogState extends State<_AudioDialog> {
  final _titleCtrl = TextEditingController();
  final _transcriptCtrl = TextEditingController();
  PlatformFile? _selectedFile;
  bool _saving = false;

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowCompression: false,
        allowMultiple: false,
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      if (!file.name.toLowerCase().endsWith('.mp3')) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sila pilih fail MP3 sahaja.')),
        );
        return;
      }

      if (file.bytes == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Fail audio tidak dapat dibaca.')),
        );
        return;
      }

      setState(() => _selectedFile = file);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memilih fail: $e')),
      );
    }
  }

  Future<void> _save() async {
    if (_titleCtrl.text.trim().isEmpty || _selectedFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Sila masukkan tajuk dan pilih fail MP3.')));
      return;
    }

    setState(() => _saving = true);

    try {
      final safeName =
          _selectedFile!.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final storagePath =
          'uploads/${DateTime.now().millisecondsSinceEpoch}_$safeName';

      await supabase.storage.from('audios').uploadBinary(
            storagePath,
            _selectedFile!.bytes!,
            fileOptions: const FileOptions(contentType: 'audio/mpeg'),
          );

      final data = context.read<DataService>();
      final ok = await data.addAudio(
        title: _titleCtrl.text.trim(),
        transcript: _transcriptCtrl.text.trim(),
        fileName: storagePath,
      );

      if (!mounted) return;
      setState(() => _saving = false);
      if (ok) {
        Navigator.of(context).pop();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(data.errorMessage ?? 'Gagal memuat naik.')));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat naik ke Supabase: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Muat Naik Audio Doa',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(
                controller: _titleCtrl,
                decoration: const InputDecoration(labelText: 'Tajuk'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _transcriptCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                    labelText: 'Teks Bacaan (untuk semakan AI)'),
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: _pickFile,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.cloud_upload_outlined,
                          color: AppColors.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _selectedFile?.name ?? 'Ketik untuk pilih fail MP3',
                          style: TextStyle(
                              color: _selectedFile == null
                                  ? Colors.grey.shade600
                                  : Colors.black87),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                      onPressed:
                          _saving ? null : () => Navigator.of(context).pop(),
                      child: const Text('Batal')),
                  const SizedBox(width: 8),
                  ElevatedButton(
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Text('Muat Naik')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
