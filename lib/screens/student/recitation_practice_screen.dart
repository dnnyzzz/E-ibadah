import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../../services/speech_service.dart';
import '../../supabase_config.dart';
import '../../theme.dart';
import '../../widgets/app_card.dart';

/// Ciri AI #2 - Latihan Bacaan Doa: pelajar merakam suara mereka membaca
/// doa/bacaan, telefon menukarkannya kepada teks terus di dalam peranti
/// (on-device speech recognition, tiada kunci API/internet diperlukan)
/// dan membandingkannya dengan teks bacaan sebenar untuk memberi maklum
/// balas.
class RecitationPracticeScreen extends StatefulWidget {
  final String title;
  final String expectedText;
  final String? audioPath;

  const RecitationPracticeScreen({
    super.key,
    required this.title,
    required this.expectedText,
    this.audioPath,
  });

  @override
  State<RecitationPracticeScreen> createState() =>
      _RecitationPracticeScreenState();
}

class _RecitationPracticeScreenState extends State<RecitationPracticeScreen> {
  final _speechToText = stt.SpeechToText();
  final _speechService = SpeechService();
  final _audioPlayer = AudioPlayer();
  late final StreamSubscription<void> _audioCompleteSubscription;
  late final StreamSubscription<Duration> _audioPositionSubscription;
  late final StreamSubscription<Duration> _audioDurationSubscription;

  bool _speechAvailable = false;
  bool _isRecording = false;
  bool _isProcessing = false;
  bool _isPlayingAudio = false;
  String? _heardText;
  int? _score;
  String? _errorText;
  Duration _audioDuration = Duration.zero;
  Duration _audioPosition = Duration.zero;
  int _activeWordIndex = -1;
  List<GlobalKey> _karaokeWordKeys = [];

  @override
  void initState() {
    super.initState();
    _audioCompleteSubscription = _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _isPlayingAudio = false;
          _activeWordIndex = -1;
        });
      }
    });
    _audioPositionSubscription =
        _audioPlayer.onPositionChanged.listen(_updateKaraokePosition);
    _audioDurationSubscription =
        _audioPlayer.onDurationChanged.listen((duration) {
      if (mounted) {
        setState(() => _audioDuration = duration);
        _updateKaraokePosition(_audioPosition);
      }
    });
    _initSpeech();
  }

  List<String> get _karaokeWords => widget.expectedText.trim().isEmpty
      ? const []
      : widget.expectedText.trim().split(RegExp(r'\s+'));

  void _updateKaraokePosition(Duration position) {
    _audioPosition = position;
    final words = _karaokeWords;
    if (!mounted || !_isPlayingAudio || words.isEmpty) return;

    final durationMilliseconds = _audioDuration.inMilliseconds;
    if (durationMilliseconds <= 0) return;

    final progress =
        (position.inMilliseconds / durationMilliseconds).clamp(0.0, 1.0);
    final activeIndex =
        ((progress * words.length).floor()).clamp(0, words.length - 1).toInt();

    if (activeIndex != _activeWordIndex) {
      setState(() => _activeWordIndex = activeIndex);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted ||
            activeIndex >= _karaokeWordKeys.length ||
            _karaokeWordKeys[activeIndex].currentContext == null) {
          return;
        }
        final activeContext = _karaokeWordKeys[activeIndex].currentContext;
        if (activeContext == null) return;
        Scrollable.ensureVisible(
          activeContext,
          duration: const Duration(milliseconds: 180),
          alignment: 0.5,
          curve: Curves.easeOut,
        );
      });
    }
  }

  Future<void> _initSpeech() async {
    final available = await _speechToText.initialize(
      onError: (error) {
        if (mounted) {
          setState(
              () => _errorText = 'Ralat pengecaman suara: ${error.errorMsg}');
        }
      },
      onStatus: (status) {
        // 'done' or 'notListening' fires when recognition finishes on its own
        if ((status == 'done' || status == 'notListening') && _isRecording) {
          _finishRecording();
        }
      },
    );
    if (mounted) setState(() => _speechAvailable = available);
    if (!available) {
      setState(() =>
          _errorText = 'Pengecaman suara tidak tersedia pada peranti ini.');
    }
  }

  @override
  void dispose() {
    _audioCompleteSubscription.cancel();
    _audioPositionSubscription.cancel();
    _audioDurationSubscription.cancel();
    _speechToText.stop();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _playAudio() async {
    if (widget.audioPath == null || widget.audioPath!.isEmpty) {
      setState(() => _errorText = 'Tiada fail audio untuk topik ini.');
      return;
    }

    try {
      setState(() {
        _isPlayingAudio = true;
        _activeWordIndex = 0;
        _audioDuration = Duration.zero;
      });
      final url =
          supabase.storage.from('audios').getPublicUrl(widget.audioPath!);
      await _audioPlayer.play(UrlSource(url));
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorText = 'Gagal memainkan audio: $e';
          _isPlayingAudio = false;
        });
      }
    }
  }

  Future<void> _stopAudio() async {
    await _audioPlayer.stop();
    if (mounted) {
      setState(() {
        _isPlayingAudio = false;
        _activeWordIndex = -1;
      });
    }
  }

  Future<void> _startRecording() async {
    setState(() {
      _errorText = null;
      _heardText = null;
      _score = null;
    });

    if (!_speechAvailable) {
      setState(() => _errorText =
          'Pengecaman suara belum sedia. Sila cuba lagi sebentar.');
      return;
    }

    final micStatus = await Permission.microphone.request();
    if (!micStatus.isGranted) {
      setState(
          () => _errorText = 'Kebenaran mikrofon diperlukan untuk merakam.');
      return;
    }

    setState(() => _isRecording = true);

    await _speechToText.listen(
      onResult: (result) {
        setState(() => _heardText = result.recognizedWords);
      },
      localeId: 'ms_MY',
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3),
      listenOptions: stt.SpeechListenOptions(
        partialResults: true,
        cancelOnError: true,
      ),
    );
  }

  Future<void> _stopAndAnalyze() async {
    await _speechToText.stop();
    // onStatus callback normally triggers _finishRecording; call directly
    // too in case stop() doesn't fire it, since it's safe to call twice.
    _finishRecording();
  }

  void _finishRecording() {
    if (!_isRecording) return;
    setState(() => _isRecording = false);

    final heard = _heardText ?? '';
    if (heard.trim().isEmpty) {
      setState(() => _errorText =
          'Tiada suara dikesan. Sila cuba merakam sekali lagi dengan jelas.');
      return;
    }

    setState(() => _isProcessing = true);
    try {
      final score = _speechService.similarityScore(heard, widget.expectedText);
      setState(() => _score = score);
    } catch (e) {
      setState(() => _errorText = 'Gagal menyemak bacaan: $e');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  String _feedbackFor(int score) {
    if (score >= 80) return 'MashaAllah! Bacaan anda sangat baik. 🌟';
    if (score >= 55) return 'Bagus! Cuba baca sekali lagi dengan lebih jelas.';
    return 'Belum tepat. Dengar semula audio contoh, kemudian cuba lagi.';
  }

  Color _scoreColor(int score) {
    if (score >= 80) return AppColors.primary;
    if (score >= 55) return Colors.orange;
    return Colors.redAccent;
  }

  Widget _buildKaraokeText() {
    if (widget.expectedText.isEmpty) {
      return const Text(
        'Tiada teks bacaan direkodkan oleh admin untuk topik ini.',
      );
    }

    final words = _karaokeWords;
    if (_karaokeWordKeys.length != words.length) {
      _karaokeWordKeys =
          List<GlobalKey>.generate(words.length, (_) => GlobalKey());
    }

    return Wrap(
      spacing: 5,
      runSpacing: 8,
      children: List.generate(words.length, (index) {
        final isActive = _isPlayingAudio && index == _activeWordIndex;
        final isPast = _isPlayingAudio && index < _activeWordIndex;
        return Container(
          key: _karaokeWordKeys[index],
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
          decoration: isActive
              ? BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.28),
                  borderRadius: BorderRadius.circular(6),
                )
              : null,
          child: Text(
            words[index],
            style: TextStyle(
              fontSize: 18,
              height: 1.5,
              fontWeight: isActive ? FontWeight.w800 : FontWeight.w500,
              color: isActive
                  ? AppColors.primary
                  : (isPast ? Colors.grey.shade500 : Colors.black87),
            ),
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Latihan Bacaan: ${widget.title}')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Teks Bacaan',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                _buildKaraokeText(),
              ],
            ),
          ),
          const SizedBox(height: 24),
          if (widget.audioPath != null && widget.audioPath!.isNotEmpty)
            Center(
              child: Column(
                children: [
                  const Text('Dengar Audio Contoh',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: _isPlayingAudio ? _stopAudio : _playAudio,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: _isPlayingAudio
                            ? Colors.redAccent
                            : AppColors.accent,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _isPlayingAudio
                            ? Icons.stop_rounded
                            : Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 28),
          Center(
            child: Column(
              children: [
                const Text('Rakam Bacaan Anda',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: _isProcessing
                      ? null
                      : (_isRecording ? _stopAndAnalyze : _startRecording),
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color:
                          _isRecording ? Colors.redAccent : AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                      color: Colors.white,
                      size: 42,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _isProcessing
                      ? 'Sedang menyemak bacaan anda...'
                      : (_isRecording
                          ? 'Sedang merakam... ketik untuk berhenti'
                          : 'Ketik untuk mula merakam bacaan anda'),
                  style: TextStyle(color: Colors.grey.shade600),
                  textAlign: TextAlign.center,
                ),
                if (_isRecording &&
                    _heardText != null &&
                    _heardText!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('"$_heardText"',
                      style: TextStyle(
                          fontStyle: FontStyle.italic,
                          color: Colors.grey.shade500),
                      textAlign: TextAlign.center),
                ],
                if (_isProcessing) ...[
                  const SizedBox(height: 12),
                  const CircularProgressIndicator(),
                ],
              ],
            ),
          ),
          if (_errorText != null) ...[
            const SizedBox(height: 20),
            Text(_errorText!,
                style: const TextStyle(color: Colors.redAccent),
                textAlign: TextAlign.center),
          ],
          if (_score != null) ...[
            const SizedBox(height: 24),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.graphic_eq, color: _scoreColor(_score!)),
                      const SizedBox(width: 8),
                      Text('Skor: $_score%',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: _scoreColor(_score!))),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(_feedbackFor(_score!)),
                  const SizedBox(height: 12),
                  const Text('AI mendengar anda menyebut:',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text('"$_heardText"',
                      style: const TextStyle(fontStyle: FontStyle.italic)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
