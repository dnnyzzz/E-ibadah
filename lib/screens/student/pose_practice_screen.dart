import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../theme.dart';

/// Ciri AI #1 - Latihan Pergerakan Solat: pelajar mengambil gambar semasa
/// membuat pergerakan solat (berdiri, ruku', sujud), dan AI Pose Estimation
/// (Google ML Kit, berjalan terus di dalam telefon) menyemak postur badan
/// secara ringkas.
///
/// NOTA: Ini adalah anggaran/heuristik mudah berdasarkan sudut sendi badan,
/// bukan penilaian solat yang sah dari segi fiqh. Sentiasa rujuk guru untuk
/// pembetulan sebenar.
class PosePracticeScreen extends StatefulWidget {
  const PosePracticeScreen({super.key});

  @override
  State<PosePracticeScreen> createState() => _PosePracticeScreenState();
}

class _PosePracticeScreenState extends State<PosePracticeScreen> {
  CameraController? _controller;
  final _poseDetector = PoseDetector(options: PoseDetectorOptions());

  bool _initializing = true;
  bool _analyzing = false;
  String? _resultLabel;
  String? _resultTip;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _setup();
  }

  Future<void> _setup() async {
    final camStatus = await Permission.camera.request();
    if (!camStatus.isGranted) {
      setState(() {
        _initializing = false;
        _errorText = 'Kebenaran kamera diperlukan untuk ciri ini.';
      });
      return;
    }
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _initializing = false;
          _errorText = 'Tiada kamera dikesan pada peranti ini.';
        });
        return;
      }
      final camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller =
          CameraController(camera, ResolutionPreset.medium, enableAudio: false);
      await controller.initialize();
      if (!mounted) return;
      setState(() {
        _controller = controller;
        _initializing = false;
      });
    } catch (e) {
      setState(() {
        _initializing = false;
        _errorText = 'Gagal memulakan kamera: $e';
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _poseDetector.close();
    super.dispose();
  }

  double _angleAtVertex(
      PoseLandmark vertex, PoseLandmark a, PoseLandmark b) {
    final v1 = math.atan2(a.y - vertex.y, a.x - vertex.x);
    final v2 = math.atan2(b.y - vertex.y, b.x - vertex.x);
    var angle = (v1 - v2) * 180 / math.pi;
    angle = angle.abs();
    if (angle > 180) angle = 360 - angle;
    return angle;
  }

  double _tiltFromVertical(PoseLandmark top, PoseLandmark bottom) {
    final dx = (bottom.x - top.x).abs();
    final dy = (bottom.y - top.y).abs();
    return math.atan2(dx, dy) * 180 / math.pi;
  }

  PoseLandmark? _midpoint(Map<PoseLandmarkType, PoseLandmark> landmarks,
      PoseLandmarkType a, PoseLandmarkType b) {
    final la = landmarks[a];
    final lb = landmarks[b];
    if (la == null || lb == null) return null;
    return PoseLandmark(
      type: a,
      x: (la.x + lb.x) / 2,
      y: (la.y + lb.y) / 2,
      z: (la.z + lb.z) / 2,
      likelihood: (la.likelihood + lb.likelihood) / 2,
    );
  }

  Future<void> _captureAndAnalyze() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    setState(() {
      _analyzing = true;
      _resultLabel = null;
      _resultTip = null;
      _errorText = null;
    });

    try {
      final file = await _controller!.takePicture();
      final inputImage = InputImage.fromFilePath(file.path);
      final poses = await _poseDetector.processImage(inputImage);

      if (poses.isEmpty) {
        setState(() {
          _resultLabel = 'Tidak Dikesan';
          _resultTip =
              'Pastikan seluruh badan anda kelihatan dalam kamera, kemudian cuba lagi.';
        });
        return;
      }

      final landmarks = poses.first.landmarks;
      final shoulder = _midpoint(
          landmarks, PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder);
      final hip =
          _midpoint(landmarks, PoseLandmarkType.leftHip, PoseLandmarkType.rightHip);
      final knee = _midpoint(
          landmarks, PoseLandmarkType.leftKnee, PoseLandmarkType.rightKnee);
      final ankle = _midpoint(
          landmarks, PoseLandmarkType.leftAnkle, PoseLandmarkType.rightAnkle);
      final nose = landmarks[PoseLandmarkType.nose];

      if (shoulder == null || hip == null || knee == null) {
        setState(() {
          _resultLabel = 'Tidak Dikesan';
          _resultTip =
              'Pastikan bahu, pinggang dan lutut anda kelihatan jelas dalam kamera.';
        });
        return;
      }

      final torsoAngle = _angleAtVertex(hip, shoulder, knee);
      final tiltDeg = _tiltFromVertical(shoulder, hip);
      final isLow = nose != null &&
          ankle != null &&
          (ankle.y - nose.y).abs() < (ankle.y - shoulder.y).abs() * 0.5;

      String label;
      String tip;

      if (tiltDeg < 20) {
        label = 'Berdiri (Qiyam)';
        tip = 'Baik! Kedudukan berdiri anda kelihatan tegak.';
      } else if (isLow) {
        label = 'Sujud';
        tip = 'Baik! Teruskan bacaan doa sujud anda.';
      } else if (torsoAngle >= 60 && tiltDeg >= 40) {
        label = "Ruku'";
        tip = (torsoAngle >= 75 && torsoAngle <= 105)
            ? "Bagus! Belakang anda lurus semasa ruku'."
            : "Cuba luruskan belakang anda semasa ruku' membentuk sudut lebih kurang 90 darjah.";
      } else {
        label = 'Kedudukan Tidak Pasti';
        tip =
            'Cuba pastikan seluruh badan kelihatan dalam kamera dan cuba lagi.';
      }

      setState(() {
        _resultLabel = label;
        _resultTip = tip;
      });
    } catch (e) {
      setState(() => _errorText = 'Gagal menganalisis: $e');
    } finally {
      if (mounted) setState(() => _analyzing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Latihan Pergerakan Solat (AI)")),
      body: _initializing
          ? const Center(child: CircularProgressIndicator())
          : (_controller == null)
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _errorText ?? 'Kamera tidak tersedia.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        "Letakkan telefon di tempat stabil, buat pergerakan "
                        "solat (berdiri, ruku', atau sujud), kemudian ketik "
                        '"Ambil Gambar & Semak".',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey.shade700),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: CameraPreview(_controller!),
                        ),
                      ),
                    ),
                    if (_resultLabel != null)
                      Container(
                        margin: const EdgeInsets.all(16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_resultLabel!,
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text(_resultTip ?? ''),
                          ],
                        ),
                      ),
                    if (_errorText != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(_errorText!,
                            style: const TextStyle(color: Colors.redAccent)),
                      ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _analyzing ? null : _captureAndAnalyze,
                          icon: _analyzing
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.camera_alt_outlined),
                          label: Text(_analyzing
                              ? 'Menganalisis...'
                              : 'Ambil Gambar & Semak'),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}
