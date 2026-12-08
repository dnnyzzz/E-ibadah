import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/media_items.dart';
import '../../services/data_service.dart';
import '../../supabase_config.dart';
import '../../theme.dart';
import '../../widgets/app_card.dart';
import '../../widgets/multimedia_video_player.dart';

/// Membolehkan admin memuat naik video dan mengaitkannya dengan satu topik.
class ManageMultimediaScreen extends StatelessWidget {
  const ManageMultimediaScreen({super.key});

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
              Text('${data.multimedia.length} fail',
                  style: TextStyle(color: Colors.grey.shade600)),
              ElevatedButton.icon(
                onPressed: data.topics.isEmpty
                    ? null
                    : () => showDialog(
                        context: context,
                        builder: (_) => const _UploadDialog()),
                icon: const Icon(Icons.upload_file),
                label: const Text('Muat Naik Video/Animasi'),
              ),
            ],
          ),
          if (data.topics.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Cipta topik dahulu sebelum memuat naik multimedia.',
                style: TextStyle(color: Colors.orange.shade800, fontSize: 13),
              ),
            ),
          const SizedBox(height: 16),
          Expanded(
            child: data.multimedia.isEmpty
                ? const Center(child: Text('Belum ada multimedia dimuat naik.'))
                : GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 320,
                      mainAxisExtent: 200,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                    ),
                    itemCount: data.multimedia.length,
                    itemBuilder: (context, index) {
                      final item = data.multimedia[index];
                      return AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary
                                        .withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(Icons.movie_outlined,
                                      color: AppColors.primary),
                                ),
                                const Spacer(),
                                IconButton(
                                  tooltip: 'Tonton video/animasi',
                                  icon: const Icon(
                                    Icons.play_circle_outline,
                                    color: AppColors.primary,
                                  ),
                                  onPressed: () => showDialog<void>(
                                    context: context,
                                    builder: (_) =>
                                        _MultimediaPreviewDialog(item: item),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline,
                                      color: Colors.redAccent),
                                  onPressed: () => context
                                      .read<DataService>()
                                      .deleteMultimedia(item.id),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(item.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                            Text(item.fileName,
                                style: TextStyle(
                                    fontSize: 12, color: Colors.grey.shade500),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 6),
                            Text(
                              item.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13),
                            ),
                            const Spacer(),
                            Text(
                              'Topik: ${item.topicRef.topicTitle}',
                              style: TextStyle(
                                  fontSize: 12, color: Colors.grey.shade600),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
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

class _MultimediaPreviewDialog extends StatelessWidget {
  final MultimediaItem item;

  const _MultimediaPreviewDialog({required this.item});

  @override
  Widget build(BuildContext context) {
    final videoUrl =
        supabase.storage.from('multimedia').getPublicUrl(item.fileName);

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              MultimediaVideoPlayer(item: item, videoUrl: videoUrl),
            ],
          ),
        ),
      ),
    );
  }
}

class _UploadDialog extends StatefulWidget {
  const _UploadDialog();

  @override
  State<_UploadDialog> createState() => _UploadDialogState();
}

class _UploadDialogState extends State<_UploadDialog> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  PlatformFile? _selectedFile;
  late String _topicId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _topicId = context.read<DataService>().topics.first.id;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.video,
        allowCompression: false,
        allowMultiple: false,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      if (!file.name.toLowerCase().endsWith('.mp4')) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sila pilih fail MP4 sahaja.')),
        );
        return;
      }
      if (file.bytes == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Fail video tidak dapat dibaca.')),
        );
        return;
      }
      if (mounted) setState(() => _selectedFile = file);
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
          content: Text('Sila masukkan tajuk dan pilih fail MP4.')));
      return;
    }
    setState(() => _saving = true);

    final file = _selectedFile!;
    final safeName = file.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final storagePath =
        'uploads/${DateTime.now().microsecondsSinceEpoch}_$safeName';
    final data = context.read<DataService>();
    var fileUploaded = false;

    try {
      await supabase.storage.from('multimedia').uploadBinary(
            storagePath,
            file.bytes!,
            fileOptions: const FileOptions(contentType: 'video/mp4'),
          );
      fileUploaded = true;

      final ok = await data.addMultimedia(
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        fileName: storagePath,
        topicId: _topicId,
      );

      if (!ok) {
        var message = data.errorMessage ?? 'Gagal menyimpan maklumat video.';
        try {
          await supabase.storage.from('multimedia').remove([storagePath]);
        } catch (e) {
          message = '$message Gagal membersihkan fail yang dimuat naik: $e';
        }
        if (!mounted) return;
        setState(() => _saving = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
        return;
      }

      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      var message = e is StorageException &&
              e.statusCode == '404' &&
              e.error == 'Bucket not found'
          ? 'Bucket Storage "multimedia" tiada. Jalankan supabase_schema.sql '
              'dalam SQL Editor untuk projek Supabase yang digunakan aplikasi.'
          : 'Gagal memuat naik video ke Supabase: $e';
      if (fileUploaded) {
        try {
          await supabase.storage.from('multimedia').remove([storagePath]);
        } catch (cleanupError) {
          message =
              '$message Gagal membersihkan fail yang dimuat naik: $cleanupError';
        }
      }
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataService>();
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Muat Naik Video / Animasi',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(
                controller: _titleCtrl,
                decoration: const InputDecoration(labelText: 'Tajuk'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Penerangan'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _topicId,
                decoration:
                    const InputDecoration(labelText: 'Kaitkan dengan Topik'),
                items: data.topics
                    .map((t) =>
                        DropdownMenuItem(value: t.id, child: Text(t.title)))
                    .toList(),
                onChanged: (v) => setState(() => _topicId = v ?? _topicId),
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: _saving ? null : _pickFile,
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
                          _selectedFile?.name ?? 'Ketik untuk pilih fail MP4',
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
