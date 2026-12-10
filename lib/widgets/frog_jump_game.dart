import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart' show Colors, Curves;

class FrogJumpGame extends FlameGame {
  FrogJumpGame() {
    camera.viewport.add(_scene);
  }

  final _FrogJumpScene _scene = _FrogJumpScene();
  int jumpCount = 0;

  void jump({required bool correct, required double progress}) {
    jumpCount++;
    _scene.jump(correct: correct, progress: progress);
    resumeEngine();
  }

  void reset() {
    _scene.reset();
    jumpCount = 0;
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    pauseEngine();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!_scene.isAnimating) pauseEngine();
  }
}

class _FrogJumpScene extends PositionComponent {
  static const _jumpDuration = 0.62;

  double _progress = 0;
  double _startProgress = 0;
  double _targetProgress = 0;
  double _elapsed = _jumpDuration;
  double _jumpHeight = 0;
  bool _isCorrectJump = false;

  bool get isAnimating => _elapsed < _jumpDuration;

  void jump({required bool correct, required double progress}) {
    _startProgress = _progress;
    _targetProgress = progress.clamp(0.0, 1.0).toDouble();
    _elapsed = 0;
    _jumpHeight = correct ? 25 : 13;
    _isCorrectJump = correct;
  }

  void reset() {
    _progress = 0;
    _startProgress = 0;
    _targetProgress = 0;
    _elapsed = _jumpDuration;
    _jumpHeight = 0;
    _isCorrectJump = false;
  }

  @override
  void onGameResize(Vector2 gameSize) {
    super.onGameResize(gameSize);
    position = Vector2.zero();
    size = gameSize.clone();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!isAnimating) return;

    _elapsed = math.min(_elapsed + dt, _jumpDuration).toDouble();
    final t = Curves.easeOutCubic.transform(_elapsed / _jumpDuration);
    _progress = _startProgress + (_targetProgress - _startProgress) * t;
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final width = size.x;
    final height = size.y;
    if (width <= 0 || height <= 0) return;

    final area = Rect.fromLTWH(0, 0, width, height);
    canvas.drawRRect(
      RRect.fromRectAndRadius(area, const Radius.circular(14)),
      Paint()..color = const Color(0xFFEAF8ED),
    );

    final trackY = height * 0.76;
    const startX = 20.0;
    final endX = width - 24;
    final trackPaint = Paint()
      ..color = const Color(0xFFB8E5C2)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(startX, trackY), Offset(endX, trackY), trackPaint);

    for (var i = 0; i < 5; i++) {
      final padX = startX + (endX - startX) * i / 4;
      final padPaint = Paint()
        ..color = i / 4 <= _progress
            ? const Color(0xFF75C98A)
            : const Color(0xFF9AD9A8);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(padX, trackY),
          width: 23,
          height: 10,
        ),
        padPaint,
      );
    }

    final flagX = width - 14;
    canvas.drawLine(
      Offset(flagX, trackY - 5),
      Offset(flagX, 9),
      Paint()
        ..color = const Color(0xFF6D5DFB)
        ..strokeWidth = 2,
    );
    final flag = Path()
      ..moveTo(flagX, 10)
      ..lineTo(flagX - 11, 14)
      ..lineTo(flagX, 19)
      ..close();
    canvas.drawPath(flag, Paint()..color = const Color(0xFFFF9F43));

    final frogX = startX + (endX - startX) * _progress;
    final hopT = (_elapsed / _jumpDuration).clamp(0.0, 1.0);
    final hopY = -math.sin((hopT * math.pi).toDouble()) * _jumpHeight;
    final frogY = trackY - 15 + hopY;
    _drawFrog(canvas, Offset(frogX, frogY));
    if (_isCorrectJump && isAnimating) {
      _drawSparkle(canvas, Offset(frogX + 16, frogY - 10), hopT);
    }
  }

  void _drawFrog(Canvas canvas, Offset center) {
    final green = Paint()..color = const Color(0xFF319B58);
    final lightGreen = Paint()..color = const Color(0xFF58BA70);
    final white = Paint()..color = Colors.white;
    final dark = Paint()..color = const Color(0xFF163C24);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + 5),
        width: 25,
        height: 18,
      ),
      green,
    );
    canvas.drawCircle(Offset(center.dx - 7, center.dy - 3), 7, lightGreen);
    canvas.drawCircle(Offset(center.dx + 7, center.dy - 3), 7, lightGreen);
    canvas.drawCircle(Offset(center.dx - 7, center.dy - 4), 3.5, white);
    canvas.drawCircle(Offset(center.dx + 7, center.dy - 4), 3.5, white);
    canvas.drawCircle(Offset(center.dx - 7, center.dy - 4), 1.7, dark);
    canvas.drawCircle(Offset(center.dx + 7, center.dy - 4), 1.7, dark);
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + 3),
        width: 10,
        height: 6,
      ),
      0.15,
      math.pi - 0.3,
      false,
      Paint()
        ..color = const Color(0xFF163C24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  void _drawSparkle(Canvas canvas, Offset center, double progress) {
    final fade = (1 - progress).clamp(0.0, 1.0);
    final paint = Paint()
      ..color = Color.fromARGB((fade * 255).round(), 255, 159, 67);
    canvas.drawCircle(center, 3.5, paint);
    canvas.drawCircle(Offset(center.dx - 8, center.dy + 7), 2, paint);
  }
}
