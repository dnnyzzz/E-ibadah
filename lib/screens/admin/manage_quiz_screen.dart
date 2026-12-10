import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/quiz.dart';
import '../../services/data_service.dart';
import '../../supabase_config.dart';
import '../../theme.dart';
import '../../widgets/app_card.dart';

class ManageQuizScreen extends StatelessWidget {
  const ManageQuizScreen({super.key});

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
              Text('${data.quizzes.length} kuiz',
                  style: TextStyle(color: Colors.grey.shade600)),
              ElevatedButton.icon(
                onPressed:
                    data.topics.isEmpty ? null : () => _openEditor(context),
                icon: const Icon(Icons.add),
                label: const Text('Kuiz Baharu'),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Cipta permainan dengan soalan pilihan berganda, susun perkataan atau jigsaw huruf.',
              style: TextStyle(fontSize: 13, color: AppColors.primaryDark),
            ),
          ),
          if (data.topics.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Cipta topik dahulu sebelum menambah kuiz.',
                style: TextStyle(color: Colors.orange.shade800, fontSize: 13),
              ),
            ),
          const SizedBox(height: 16),
          Expanded(
            child: data.quizzes.isEmpty
                ? const Center(child: Text('Belum ada kuiz.'))
                : ListView.separated(
                    itemCount: data.quizzes.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final quiz = data.quizzes[index];
                      final topicMatch =
                          data.topics.where((t) => t.id == quiz.topicId);
                      final topicTitle = topicMatch.isNotEmpty
                          ? topicMatch.first.title
                          : 'Topik tidak diketahui';
                      return AppCard(
                        child: Row(
                          children: [
                            const CircleAvatar(
                              backgroundColor: Color(0x1A0F7A5F),
                              child: Icon(Icons.quiz_outlined,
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
                                      'Topik: $topicTitle · ${quiz.questions.length} soalan',
                                      style: TextStyle(
                                          color: Colors.grey.shade600,
                                          fontSize: 13)),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () =>
                                  _openEditor(context, existing: quiz),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.redAccent),
                              onPressed: () async {
                                await context
                                    .read<DataService>()
                                    .deleteQuiz(quiz.id);
                              },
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

  void _openEditor(BuildContext context, {Quiz? existing}) {
    showDialog(
      context: context,
      builder: (_) => _QuizEditorDialog(existing: existing),
    );
  }
}

class _QuizEditorDialog extends StatefulWidget {
  final Quiz? existing;
  const _QuizEditorDialog({this.existing});

  @override
  State<_QuizEditorDialog> createState() => _QuizEditorDialogState();
}

class _QuizEditorDialogState extends State<_QuizEditorDialog> {
  late TextEditingController _titleCtrl;
  late String _topicId;
  late List<QuizQuestion> _questions;
  late List<PlatformFile?> _questionImageFiles;
  late List<List<PlatformFile?>> _optionImageFiles;
  final ScrollController _questionsScrollController = ScrollController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final data = context.read<DataService>();
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _topicId = widget.existing?.topicId ?? data.topics.first.id;
    _questions = widget.existing?.questions
            .map((q) => QuizQuestion(
                  question: q.question,
                  questionImagePath: q.questionImagePath,
                  type: q.type,
                  correctAnswer: q.correctAnswer,
                  options: List.of(q.options),
                  optionImagePaths: List.of(q.optionImagePaths),
                  correctIndex: q.correctIndex,
                ))
            .toList() ??
        [];
    if (_questions.isEmpty) _questions.add(_newQuestion());
    _questionImageFiles =
        List<PlatformFile?>.filled(_questions.length, null, growable: true);
    _optionImageFiles = _questions
        .map((question) =>
            List<PlatformFile?>.filled(question.options.length, null))
        .toList();
  }

  QuizQuestion _newQuestion() => QuizQuestion(
        question: '',
        type: QuizQuestionType.multipleChoice,
        options: ['', '', '', ''],
        optionImagePaths: ['', '', '', ''],
        correctIndex: 0,
      );

  void _addQuestion() {
    setState(() {
      _questions.add(_newQuestion());
      _questionImageFiles.add(null);
      _optionImageFiles.add(List<PlatformFile?>.filled(4, null));
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_questionsScrollController.hasClients) {
        _questionsScrollController.animateTo(
          _questionsScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _pickImage(void Function(PlatformFile file) onSelected) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
        allowMultiple: false,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      if (file.bytes == null) {
        throw Exception('Fail gambar tidak dapat dibaca.');
      }
      if (mounted) setState(() => onSelected(file));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memilih gambar: $e')),
      );
    }
  }

  String _contentType(PlatformFile file) {
    switch (file.extension?.toLowerCase()) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        throw Exception('Format gambar tidak disokong.');
    }
  }

  Future<String> _uploadImage(PlatformFile file) async {
    final safeName = file.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final path = 'quiz/${DateTime.now().microsecondsSinceEpoch}_$safeName';
    await supabase.storage.from('quiz-images').uploadBinary(
          path,
          file.bytes!,
          fileOptions: FileOptions(contentType: _contentType(file)),
        );
    return path;
  }

  Future<String?> _cleanupUploadedImages(List<String> paths) async {
    if (paths.isEmpty) return null;
    try {
      await supabase.storage.from('quiz-images').remove(paths);
      return null;
    } catch (e) {
      return ' Gagal membersihkan gambar yang dimuat naik: $e';
    }
  }

  Future<void> _save() async {
    if (_titleCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sila masukkan tajuk kuiz.')));
      return;
    }
    for (var qIndex = 0; qIndex < _questions.length; qIndex++) {
      final question = _questions[qIndex];
      final hasQuestionImage = _questionImageFiles[qIndex] != null ||
          (question.questionImagePath?.isNotEmpty ?? false);
      if (question.question.trim().isEmpty && !hasQuestionImage) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content:
                Text('Masukkan teks atau gambar untuk soalan ${qIndex + 1}.')));
        return;
      }
      if (question.type == QuizQuestionType.multipleChoice) {
        for (var optionIndex = 0;
            optionIndex < question.options.length;
            optionIndex++) {
          final hasOptionImage =
              _optionImageFiles[qIndex][optionIndex] != null ||
                  question.optionImagePaths[optionIndex].isNotEmpty;
          if (question.options[optionIndex].trim().isEmpty && !hasOptionImage) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(
                    'Masukkan teks atau gambar untuk pilihan ${optionIndex + 1} dalam soalan ${qIndex + 1}.')));
            return;
          }
        }
      } else {
        final answerParts = question.correctAnswer
            .trim()
            .split(RegExp(r'\s+'))
            .where((part) => part.isNotEmpty)
            .toList();
        final isValidAnswer = question.type == QuizQuestionType.jigsaw
            ? question.correctAnswer.trim().length >= 2
            : answerParts.length >= 2;
        if (!isValidAnswer) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(question.type == QuizQuestionType.jigsaw
                ? 'Masukkan perkataan sekurang-kurangnya dua huruf untuk soalan ${qIndex + 1}.'
                : 'Masukkan sekurang-kurangnya dua bahagian perkataan untuk soalan ${qIndex + 1}.'),
          ));
          return;
        }
      }
    }

    setState(() => _saving = true);
    final data = context.read<DataService>();
    final uploadedPaths = <String>[];
    try {
      final questionsToSave = <QuizQuestion>[];
      for (var qIndex = 0; qIndex < _questions.length; qIndex++) {
        final question = _questions[qIndex];
        var questionImagePath = question.questionImagePath;
        final questionImageFile = _questionImageFiles[qIndex];
        if (questionImageFile != null) {
          questionImagePath = await _uploadImage(questionImageFile);
          uploadedPaths.add(questionImagePath);
        }

        final optionImagePaths = List<String>.of(question.optionImagePaths);
        for (var optionIndex = 0;
            optionIndex < question.options.length;
            optionIndex++) {
          final imageFile = _optionImageFiles[qIndex][optionIndex];
          if (imageFile != null) {
            optionImagePaths[optionIndex] = await _uploadImage(imageFile);
            uploadedPaths.add(optionImagePaths[optionIndex]);
          }
        }
        questionsToSave.add(QuizQuestion(
          question: question.question.trim(),
          questionImagePath: questionImagePath,
          type: question.type,
          correctAnswer: question.correctAnswer.trim(),
          options: question.options.map((option) => option.trim()).toList(),
          optionImagePaths: optionImagePaths,
          correctIndex: question.correctIndex,
        ));
      }

      final ok = widget.existing == null
          ? await data.addQuiz(
              _titleCtrl.text.trim(), _topicId, questionsToSave)
          : await data.updateQuiz(widget.existing!.id, _titleCtrl.text.trim(),
              _topicId, questionsToSave);
      if (!ok) {
        final cleanupError = await _cleanupUploadedImages(uploadedPaths);
        if (!mounted) return;
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              '${data.errorMessage ?? 'Gagal menyimpan kuiz.'}${cleanupError ?? ''}'),
        ));
        return;
      }
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      final cleanupError = await _cleanupUploadedImages(uploadedPaths);
      if (!mounted) return;
      setState(() => _saving = false);
      final isMissingBucket = e is StorageException &&
          e.statusCode == '404' &&
          e.error == 'Bucket not found';
      final message = isMissingBucket
          ? 'Bucket Storage "quiz-images" tiada. Jalankan supabase_schema.sql dalam SQL Editor.'
          : 'Gagal menyimpan gambar kuiz: $e';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$message${cleanupError ?? ''}')),
      );
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _questionsScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataService>();
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 640),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.existing == null ? 'Cipta Kuiz' : 'Edit Kuiz',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(
                controller: _titleCtrl,
                decoration: const InputDecoration(labelText: 'Tajuk Kuiz'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _topicId,
                decoration: const InputDecoration(labelText: 'Topik'),
                items: data.topics
                    .map((t) =>
                        DropdownMenuItem(value: t.id, child: Text(t.title)))
                    .toList(),
                onChanged: (v) => setState(() => _topicId = v ?? _topicId),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.builder(
                  controller: _questionsScrollController,
                  itemCount: _questions.length,
                  itemBuilder: (context, qIndex) {
                    final q = _questions[qIndex];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  initialValue: q.question,
                                  decoration: InputDecoration(
                                      labelText: 'Soalan ${qIndex + 1}'),
                                  onChanged: (v) => q.question = v,
                                ),
                              ),
                              if (_questions.length > 1)
                                IconButton(
                                  icon: const Icon(Icons.close, size: 18),
                                  onPressed: () => setState(() {
                                    _questions.removeAt(qIndex);
                                    _questionImageFiles.removeAt(qIndex);
                                    _optionImageFiles.removeAt(qIndex);
                                  }),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<QuizQuestionType>(
                            initialValue: q.type,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Jenis soalan',
                              isDense: true,
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: QuizQuestionType.multipleChoice,
                                child: Text('Pilihan berganda'),
                              ),
                              DropdownMenuItem(
                                value: QuizQuestionType.dragDrop,
                                child: Text('Susun bahagian (drag & drop)'),
                              ),
                              DropdownMenuItem(
                                value: QuizQuestionType.jigsaw,
                                child:
                                    Text('Jigsaw huruf (lengkapkan perkataan)'),
                              ),
                            ],
                            onChanged: (type) {
                              if (type != null) {
                                setState(() => q.type = type);
                              }
                            },
                          ),
                          if (q.type != QuizQuestionType.multipleChoice)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: TextFormField(
                                key: ValueKey('answer-$qIndex-${q.type}'),
                                initialValue: q.correctAnswer,
                                decoration: InputDecoration(
                                  labelText: q.type == QuizQuestionType.jigsaw
                                      ? 'Perkataan untuk dilengkapkan'
                                      : 'Jawapan mengikut susunan (pisahkan dengan ruang)',
                                  helperText: q.type == QuizQuestionType.jigsaw
                                      ? 'Pelajar akan menyusun huruf yang dicampur.'
                                      : 'Setiap perkataan akan dicampur untuk disusun semula.',
                                ),
                                onChanged: (value) => q.correctAnswer = value,
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.only(left: 12, top: 4),
                            child: _QuizImageAttachment(
                              label: 'Pilih gambar soalan',
                              pendingFile: _questionImageFiles[qIndex],
                              imagePath: q.questionImagePath,
                              onPick: () => _pickImage(
                                  (file) => _questionImageFiles[qIndex] = file),
                              onRemove: () => setState(() {
                                _questionImageFiles[qIndex] = null;
                                q.questionImagePath = null;
                              }),
                            ),
                          ),
                          if (q.type == QuizQuestionType.multipleChoice)
                            for (int i = 0; i < q.options.length; i++)
                              Column(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Row(
                                      children: [
                                        Radio<int>(
                                          value: i,
                                          groupValue: q.correctIndex,
                                          onChanged: (v) => setState(
                                              () => q.correctIndex = v ?? 0),
                                        ),
                                        Expanded(
                                          child: TextFormField(
                                            initialValue: q.options[i],
                                            decoration: InputDecoration(
                                                labelText: 'Pilihan ${i + 1}',
                                                isDense: true),
                                            onChanged: (v) => q.options[i] = v,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(left: 58),
                                    child: _QuizImageAttachment(
                                      compact: true,
                                      label: 'Pilih gambar pilihan ${i + 1}',
                                      pendingFile: _optionImageFiles[qIndex][i],
                                      imagePath: q.optionImagePaths[i],
                                      onPick: () => _pickImage((file) =>
                                          _optionImageFiles[qIndex][i] = file),
                                      onRemove: () => setState(() {
                                        _optionImageFiles[qIndex][i] = null;
                                        q.optionImagePaths[i] = '';
                                      }),
                                    ),
                                  ),
                                ],
                              ),
                          const Divider(),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: _addQuestion,
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah Soalan'),
                  ),
                  Row(
                    children: [
                      TextButton(
                        onPressed:
                            _saving ? null : () => Navigator.of(context).pop(),
                        child: const Text('Batal'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                          onPressed: _saving ? null : _save,
                          child: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white))
                              : const Text('Simpan')),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuizImageAttachment extends StatelessWidget {
  final String label;
  final PlatformFile? pendingFile;
  final String? imagePath;
  final VoidCallback onPick;
  final VoidCallback onRemove;
  final bool compact;

  const _QuizImageAttachment({
    required this.label,
    required this.pendingFile,
    required this.imagePath,
    required this.onPick,
    required this.onRemove,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = pendingFile != null || (imagePath?.isNotEmpty ?? false);
    final image = pendingFile != null
        ? Image.memory(pendingFile!.bytes!, fit: BoxFit.contain)
        : hasImage
            ? Image.network(
                supabase.storage.from('quiz-images').getPublicUrl(imagePath!),
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) =>
                    const Icon(Icons.broken_image_outlined),
              )
            : null;

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        OutlinedButton.icon(
          onPressed: onPick,
          icon: const Icon(Icons.image_outlined, size: 18),
          label: Text(hasImage ? 'Tukar gambar' : label),
        ),
        if (image != null)
          SizedBox(
            width: compact ? 64 : 96,
            height: compact ? 44 : 64,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(6),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: image,
              ),
            ),
          ),
        if (hasImage)
          IconButton(
            tooltip: 'Buang gambar',
            visualDensity: VisualDensity.compact,
            onPressed: onRemove,
            icon: const Icon(Icons.close, size: 18),
          ),
      ],
    );
  }
}
