import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/quiz.dart';
import '../../services/auth_service.dart';
import '../../services/data_service.dart';
import '../../supabase_config.dart';
import '../../theme.dart';
import '../../widgets/app_card.dart';
import '../../widgets/frog_jump_game.dart';

class QuizPlayScreen extends StatefulWidget {
  final Quiz quiz;
  const QuizPlayScreen({super.key, required this.quiz});

  @override
  State<QuizPlayScreen> createState() => _QuizPlayScreenState();
}

class _QuizPlayScreenState extends State<QuizPlayScreen> {
  late final FrogJumpGame _frogGame = FrogJumpGame();
  late List<int?> _answers;
  late List<List<String>> _scrambledPieces;
  late List<List<String>?> _interactiveAnswers;
  late List<bool> _checked;
  late List<bool?> _correct;
  int _current = 0;
  int _streak = 0;
  int _bestStreak = 0;
  bool _submitted = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _resetGame();
  }

  void _resetGame() {
    _frogGame.reset();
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
    _checked = List.filled(widget.quiz.questions.length, false);
    _correct = List<bool?>.filled(widget.quiz.questions.length, null);
    _current = 0;
    _streak = 0;
    _bestStreak = 0;
    _submitted = false;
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

  int get _score => _correct.where((answer) => answer == true).length;

  bool get _hasAnswer {
    final question = widget.quiz.questions[_current];
    return question.type == QuizQuestionType.multipleChoice
        ? _answers[_current] != null
        : _interactiveAnswers[_current] != null;
  }

  bool _isAnswerCorrect(int index) {
    final question = widget.quiz.questions[index];
    if (question.type == QuizQuestionType.multipleChoice) {
      return _answers[index] == question.correctIndex;
    }
    final answer = _interactiveAnswers[index];
    final expected = _answerPieces(question);
    if (answer == null || answer.length != expected.length) return false;
    return List.generate(answer.length, (i) => i)
        .every((i) => answer[i].toLowerCase() == expected[i].toLowerCase());
  }

  void _checkAnswer() {
    if (!_hasAnswer || _checked[_current]) return;
    final isCorrect = _isAnswerCorrect(_current);
    setState(() {
      _checked[_current] = true;
      _correct[_current] = isCorrect;
      if (isCorrect) {
        _streak++;
        if (_streak > _bestStreak) _bestStreak = _streak;
      } else {
        _streak = 0;
      }
    });
    _frogGame.jump(
      correct: isCorrect,
      progress: (_current + 1) / widget.quiz.questions.length,
    );
  }

  String _correctAnswerLabel(QuizQuestion question) {
    if (question.type == QuizQuestionType.multipleChoice) {
      final index = question.correctIndex;
      return index >= 0 && index < question.options.length
          ? question.options[index]
          : '';
    }
    return question.correctAnswer;
  }

  void _continue() {
    if (_current == widget.quiz.questions.length - 1) {
      _submit();
    } else {
      setState(() => _current++);
    }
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
      return _QuizResults(
        title: widget.quiz.title,
        score: _score,
        total: widget.quiz.questions.length,
        bestStreak: _bestStreak,
        onReplay: () => setState(_resetGame),
        onExit: () => Navigator.of(context).pop(),
      );
    }

    if (widget.quiz.questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.quiz.title)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.sports_esports_outlined,
                    size: 56, color: AppColors.primary),
                const SizedBox(height: 12),
                const Text('Permainan ini belum ada soalan lagi.'),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Kembali'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final q = widget.quiz.questions[_current];
    final total = widget.quiz.questions.length;
    final isChecked = _checked[_current];
    final isCorrect = _correct[_current] == true;

    return Scaffold(
      appBar: AppBar(title: Text(widget.quiz.title)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _FrogProgress(
                game: _frogGame,
                current: _current,
                total: total,
                score: _score,
                streak: _streak,
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFE9E6FF), Color(0xFFF7F5FF)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'LILYPAD ${_current + 1}',
                            style: const TextStyle(
                              color: AppColors.primaryDark,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (q.question.trim().isNotEmpty)
                            Text(
                              q.question,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                height: 1.3,
                              ),
                            ),
                          if (q.questionImagePath?.isNotEmpty ?? false) ...[
                            const SizedBox(height: 12),
                            _QuizImage(imagePath: q.questionImagePath!),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (q.type == QuizQuestionType.multipleChoice)
                      ...List.generate(
                        q.options.length,
                        (i) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _GameAnswerCard(
                            label: q.options[i],
                            imagePath: q.optionImagePaths[i],
                            index: i,
                            selected: _answers[_current] == i,
                            checked: isChecked,
                            correct: i == q.correctIndex,
                            disabled: isChecked,
                            onTap: () => setState(() => _answers[_current] = i),
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        height: 300,
                        child: _InteractiveAnswer(
                          key: ValueKey('interactive-answer-$_current'),
                          question: q,
                          pieces: _interactiveAnswers[_current] ??
                              _scrambledPieces[_current],
                          enabled: !isChecked,
                          onChanged: (pieces) => setState(
                              () => _interactiveAnswers[_current] = pieces),
                        ),
                      ),
                    if (isChecked) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isCorrect
                              ? const Color(0xFFE5F8EC)
                              : const Color(0xFFFFECE8),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              isCorrect
                                  ? Icons.stars_rounded
                                  : Icons.lightbulb_outline_rounded,
                              color: isCorrect
                                  ? const Color(0xFF16834A)
                                  : const Color(0xFFB94D38),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                isCorrect
                                    ? 'Hebat! Katak anda melompat lebih jauh!'
                                    : 'Belum tepat. Jawapan yang betul: ${_correctAnswerLabel(q)}',
                                style: TextStyle(
                                  color: isCorrect
                                      ? const Color(0xFF126A3C)
                                      : const Color(0xFF963A2A),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _submitting
                    ? null
                    : isChecked
                        ? _continue
                        : (_hasAnswer ? _checkAnswer : null),
                icon: Icon(isChecked
                    ? (_current == total - 1
                        ? Icons.flag_rounded
                        : Icons.arrow_forward_rounded)
                    : Icons.check_rounded),
                label: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : Text(
                        isChecked
                            ? (_current == total - 1
                                ? 'Tamatkan permainan'
                                : 'Lompat seterusnya')
                            : 'Semak jawapan',
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FrogProgress extends StatelessWidget {
  final FrogJumpGame game;
  final int current;
  final int total;
  final int score;
  final int streak;

  const _FrogProgress({
    required this.game,
    required this.current,
    required this.total,
    required this.score,
    required this.streak,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.sports_esports, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Lompatan ${current + 1} / $total',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              _StatusPill(
                icon: Icons.star_rounded,
                label: '$score',
                color: AppColors.accent,
              ),
              if (streak > 1) ...[
                const SizedBox(width: 6),
                _StatusPill(
                  icon: Icons.local_fire_department_rounded,
                  label: '$streak',
                  color: const Color(0xFFE76F32),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 58,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: GameWidget(game: game),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatusPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 3),
            Text(label,
                style: TextStyle(fontWeight: FontWeight.w700, color: color)),
          ],
        ),
      );
}

class _GameAnswerCard extends StatelessWidget {
  final String label;
  final String imagePath;
  final int index;
  final bool selected;
  final bool checked;
  final bool correct;
  final bool disabled;
  final VoidCallback onTap;

  const _GameAnswerCard({
    required this.label,
    required this.imagePath,
    required this.index,
    required this.selected,
    required this.checked,
    required this.correct,
    required this.disabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final letter = String.fromCharCode(65 + index);
    final isCorrectReveal = checked && correct;
    final isWrongSelection = checked && selected && !correct;
    final color = isCorrectReveal
        ? const Color(0xFF16834A)
        : isWrongSelection
            ? const Color(0xFFD95D4F)
            : selected
                ? AppColors.primary
                : Colors.grey.shade300;
    final background = isCorrectReveal
        ? const Color(0xFFE5F8EC)
        : isWrongSelection
            ? const Color(0xFFFFECE8)
            : selected
                ? const Color(0xFFF0EEFF)
                : Colors.white;

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: disabled ? null : onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border.all(
                color: color, width: selected || isCorrectReveal ? 2 : 1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  checked && (selected || correct)
                      ? (correct ? '✓' : '×')
                      : letter,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (label.trim().isNotEmpty) Text(label),
                    if (imagePath.isNotEmpty) ...[
                      if (label.trim().isNotEmpty) const SizedBox(height: 8),
                      _QuizImage(imagePath: imagePath, maxHeight: 112),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuizResults extends StatelessWidget {
  final String title;
  final int score;
  final int total;
  final int bestStreak;
  final VoidCallback onReplay;
  final VoidCallback onExit;

  const _QuizResults({
    required this.title,
    required this.score,
    required this.total,
    required this.bestStreak,
    required this.onReplay,
    required this.onExit,
  });

  @override
  Widget build(BuildContext context) {
    final percent = total == 0 ? 0 : (score / total * 100).round();
    final passed = percent >= 60;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: AppCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      color: passed
                          ? const Color(0xFFFFF0D8)
                          : const Color(0xFFE9E6FF),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      passed
                          ? Icons.emoji_events_rounded
                          : Icons.replay_rounded,
                      size: 52,
                      color: passed ? AppColors.accent : AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    passed ? 'MashaAllah, syabas!' : 'Teruskan mencuba!',
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w800),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text('Skor anda: $score / $total ($percent%)',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(
                    'Rentetan terbaik: $bestStreak jawapan betul',
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: onReplay,
                      icon: const Icon(Icons.replay_rounded),
                      label: const Text('Main semula'),
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: onExit,
                      child: const Text('Kembali ke Kuiz'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InteractiveAnswer extends StatefulWidget {
  final QuizQuestion question;
  final List<String> pieces;
  final bool enabled;
  final ValueChanged<List<String>> onChanged;

  const _InteractiveAnswer({
    super.key,
    required this.question,
    required this.pieces,
    required this.enabled,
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
              if (!widget.enabled) return;
              if (newIndex > oldIndex) newIndex--;
              _movePiece(oldIndex, newIndex);
            },
            itemBuilder: (context, index) => Card(
              key: ValueKey('$index-${_pieces[index]}'),
              child: ListTile(
                leading: ReorderableDragStartListener(
                  index: index,
                  enabled: widget.enabled,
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
                      onPressed: index == 0 || !widget.enabled
                          ? null
                          : () => _movePiece(index, index - 1),
                      icon: const Icon(Icons.arrow_upward),
                    ),
                    IconButton(
                      tooltip: 'Turunkan item',
                      onPressed: index == _pieces.length - 1 || !widget.enabled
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
