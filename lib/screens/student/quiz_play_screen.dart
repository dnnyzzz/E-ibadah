import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/quiz.dart';
import '../../services/auth_service.dart';
import '../../services/data_service.dart';
import '../../supabase_config.dart';
import '../../theme.dart';
import '../../widgets/app_card.dart';

class QuizPlayScreen extends StatefulWidget {
  final Quiz quiz;
  const QuizPlayScreen({super.key, required this.quiz});

  @override
  State<QuizPlayScreen> createState() => _QuizPlayScreenState();
}

class _QuizPlayScreenState extends State<QuizPlayScreen> {
  late List<int?> _answers;
  late List<List<String>> _scrambledPieces;
  late List<List<String>?> _interactiveAnswers;
  int _current = 0;
  bool _submitted = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _answers = List.filled(widget.quiz.questions.length, null);
    _scrambledPieces = widget.quiz.questions.map((question) {
      final pieces = _piecesFor(question);
      if (pieces.isEmpty) return pieces;
      pieces.shuffle(Random(question.hashCode));
      if (listEquals(pieces, _answerPieces(question)) && pieces.length > 1) {
        pieces.add(pieces.removeAt(0));
      }
      return pieces;
    }).toList();
    _interactiveAnswers =
        List<List<String>?>.filled(widget.quiz.questions.length, null);
  }

  List<String> _answerPieces(QuizQuestion question) =>
      question.type == QuizQuestionType.jigsaw
          ? question.correctAnswer.split('')
          : question.correctAnswer
              .trim()
              .split(RegExp(r'\s+'))
              .where((piece) => piece.isNotEmpty)
              .toList();

  List<String> _piecesFor(QuizQuestion question) => _answerPieces(question);

  int get _score {
    int s = 0;
    for (int i = 0; i < widget.quiz.questions.length; i++) {
      final question = widget.quiz.questions[i];
      if (question.type == QuizQuestionType.multipleChoice) {
        if (_answers[i] == question.correctIndex) s++;
      } else if (_interactiveAnswers[i] != null &&
          listEquals(_interactiveAnswers[i], _answerPieces(question))) {
        s++;
      }
    }
    return s;
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    final auth = context.read<AuthService>();
    final user = auth.currentUser;
    if (user != null) {
      await context.read<DataService>().recordResult(
          user.id, widget.quiz.id, _score, widget.quiz.questions.length);
    }
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _submitted = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_submitted) {
      final total = widget.quiz.questions.length;
      final pct = total == 0 ? 0 : (_score / total * 100).round();
      return Scaffold(
        appBar: AppBar(title: Text(widget.quiz.title)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: AppCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    pct >= 60 ? Icons.emoji_events : Icons.replay,
                    size: 56,
                    color: pct >= 60 ? AppColors.accent : Colors.grey,
                  ),
                  const SizedBox(height: 12),
                  Text('Skor anda: $_score / $total ($pct%)',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text(
                    pct >= 60
                        ? 'MashaAllah, syabas!'
                        : 'Jangan risau, cuba lagi ya!',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Kembali ke Topik'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final q = widget.quiz.questions[_current];
    final total = widget.quiz.questions.length;

    return Scaffold(
      appBar: AppBar(title: Text(widget.quiz.title)),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LinearProgressIndicator(
              value: (_current + 1) / total,
              backgroundColor: Colors.grey.shade200,
              color: AppColors.primary,
            ),
            const SizedBox(height: 8),
            Text('Soalan ${_current + 1} daripada $total',
                style: TextStyle(color: Colors.grey.shade600)),
            const SizedBox(height: 16),
            if (q.question.trim().isNotEmpty)
              Text(q.question,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w600)),
            if (q.questionImagePath?.isNotEmpty ?? false) ...[
              const SizedBox(height: 12),
              _QuizImage(imagePath: q.questionImagePath!),
            ],
            const SizedBox(height: 20),
            Expanded(
              child: q.type == QuizQuestionType.multipleChoice
                  ? ListView.separated(
                      itemCount: q.options.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final selected = _answers[_current] == i;
                        return InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => setState(() => _answers[_current] = i),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.primary.withOpacity(0.1)
                                  : Colors.white,
                              border: Border.all(
                                color: selected
                                    ? AppColors.primary
                                    : Colors.grey.shade300,
                                width: selected ? 2 : 1,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  selected
                                      ? Icons.check_circle
                                      : Icons.circle_outlined,
                                  color: selected
                                      ? AppColors.primary
                                      : Colors.grey,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (q.options[i].trim().isNotEmpty)
                                        Text(q.options[i]),
                                      if (q.optionImagePaths[i].isNotEmpty) ...[
                                        if (q.options[i].trim().isNotEmpty)
                                          const SizedBox(height: 8),
                                        _QuizImage(
                                          imagePath: q.optionImagePaths[i],
                                          maxHeight: 112,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    )
                  : _InteractiveAnswer(
                      key: ValueKey('interactive-answer-$_current'),
                      question: q,
                      pieces: _interactiveAnswers[_current] ??
                          _scrambledPieces[_current],
                      onChanged: (pieces) => setState(
                          () => _interactiveAnswers[_current] = pieces),
                    ),
            ),
            Row(
              children: [
                if (_current > 0)
                  Expanded(
                    child: OutlinedButton(
                      onPressed:
                          _submitting ? null : () => setState(() => _current--),
                      child: const Text('Sebelumnya'),
                    ),
                  ),
                if (_current > 0) const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: ((q.type == QuizQuestionType.multipleChoice
                                ? _answers[_current] == null
                                : _interactiveAnswers[_current] == null) ||
                            _submitting)
                        ? null
                        : () {
                            if (_current == total - 1) {
                              _submit();
                            } else {
                              setState(() => _current++);
                            }
                          },
                    child: _submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : Text(_current == total - 1 ? 'Hantar' : 'Seterusnya'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InteractiveAnswer extends StatefulWidget {
  final QuizQuestion question;
  final List<String> pieces;
  final ValueChanged<List<String>> onChanged;

  const _InteractiveAnswer({
    super.key,
    required this.question,
    required this.pieces,
    required this.onChanged,
  });

  @override
  State<_InteractiveAnswer> createState() => _InteractiveAnswerState();
}

class _InteractiveAnswerState extends State<_InteractiveAnswer> {
  late List<String> _pieces;

  @override
  void initState() {
    super.initState();
    _pieces = List.of(widget.pieces);
  }

  void _movePiece(int oldIndex, int newIndex) {
    setState(() {
      final piece = _pieces.removeAt(oldIndex);
      _pieces.insert(newIndex, piece);
      widget.onChanged(List.of(_pieces));
    });
  }

  @override
  Widget build(BuildContext context) {
    final isJigsaw = widget.question.type == QuizQuestionType.jigsaw;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isJigsaw
              ? 'Seret huruf untuk melengkapkan perkataan:'
              : 'Seret perkataan untuk menyusun jawapan:',
          style: TextStyle(color: Colors.grey.shade700),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ReorderableListView.builder(
            buildDefaultDragHandles: false,
            itemCount: _pieces.length,
            onReorder: (oldIndex, newIndex) {
              if (newIndex > oldIndex) newIndex--;
              _movePiece(oldIndex, newIndex);
            },
            itemBuilder: (context, index) => Card(
              key: ValueKey('$index-${_pieces[index]}'),
              child: ListTile(
                leading: ReorderableDragStartListener(
                  index: index,
                  child: const Icon(Icons.drag_handle),
                ),
                title: Center(
                  child: Text(
                    _pieces[index],
                    style: TextStyle(
                      fontSize: isJigsaw ? 22 : 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Naikkan item',
                      onPressed: index == 0
                          ? null
                          : () => _movePiece(index, index - 1),
                      icon: const Icon(Icons.arrow_upward),
                    ),
                    IconButton(
                      tooltip: 'Turunkan item',
                      onPressed: index == _pieces.length - 1
                          ? null
                          : () => _movePiece(index, index + 1),
                      icon: const Icon(Icons.arrow_downward),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _QuizImage extends StatelessWidget {
  final String imagePath;
  final double maxHeight;

  const _QuizImage({
    required this.imagePath,
    this.maxHeight = 220,
  });

  @override
  Widget build(BuildContext context) {
    final imageUrl =
        supabase.storage.from('quiz-images').getPublicUrl(imagePath);
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: 420, maxHeight: maxHeight),
      child: Image.network(
        imageUrl,
        fit: BoxFit.contain,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return SizedBox(
            height: 80,
            child: Center(
              child: CircularProgressIndicator(
                value: progress.expectedTotalBytes == null
                    ? null
                    : progress.cumulativeBytesLoaded /
                        progress.expectedTotalBytes!,
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) => const Padding(
          padding: EdgeInsets.all(8),
          child: Icon(Icons.broken_image_outlined, color: Colors.grey),
        ),
      ),
    );
  }
}
