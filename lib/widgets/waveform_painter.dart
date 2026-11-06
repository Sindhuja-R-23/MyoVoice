import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class LiveWaveformPainter extends CustomPainter {
  final List<double> data;
  final Color color;
  final bool showGrid;
  final bool fillUnder;
  final double strokeWidth;

  LiveWaveformPainter({
    required this.data,
    required this.color,
    this.showGrid = true,
    this.fillUnder = true,
    this.strokeWidth = 2.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Background Grid
    if (showGrid) {
      final gridPaint = Paint()
        ..color = AppColors.borders.withValues(alpha: 0.45)
        ..strokeWidth = 0.8;

      // Horizontal grid lines
      for (int i = 1; i <= 3; i++) {
        final y = size.height * (i / 4);
        canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
      }

      // Center baseline
      final centerPaint = Paint()
        ..color = AppColors.cyanAccent.withValues(alpha: 0.25)
        ..strokeWidth = 1.0;
      canvas.drawLine(
        Offset(0, size.height * 0.5),
        Offset(size.width, size.height * 0.5),
        centerPaint,
      );

      // Vertical time subdivisions
      for (int i = 1; i <= 6; i++) {
        final x = size.width * (i / 7);
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
      }
    }

    if (data.isEmpty) return;

    final points = <Offset>[];
    final step = size.width / (data.length - 1);
    final midY = size.height * 0.5;

    for (int i = 0; i < data.length; i++) {
      final x = i * step;
      // data values are normalized between -1.0 and 1.0
      final y = midY - (data[i] * (size.height * 0.42));
      points.add(Offset(x, y.clamp(2.0, size.height - 2.0)));
    }

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }

    // Fill under curve
    if (fillUnder) {
      final fillPath = Path.from(path)
        ..lineTo(points.last.dx, midY)
        ..lineTo(points.first.dx, midY)
        ..close();

      final fillGradient = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: 0.22),
          color.withValues(alpha: 0.02),
        ],
      );

      final fillPaint = Paint()
        ..shader = fillGradient.createShader(Rect.fromLTWH(0, 0, size.width, size.height))
        ..style = PaintingStyle.fill;

      canvas.drawPath(fillPath, fillPaint);
    }

    // Outer Glow Path
    final glowPaint = Paint()
      ..color = color.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * 2.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

    // Sharp Core Wave Path
    final corePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, glowPaint);
    canvas.drawPath(path, corePaint);
  }

  @override
  bool shouldRepaint(covariant LiveWaveformPainter oldDelegate) => true;
}

class StaticWaveformPainter extends CustomPainter {
  final Color color;
  final int seed;

  StaticWaveformPainter({required this.color, required this.seed});

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = AppColors.borders.withValues(alpha: 0.5)
      ..strokeWidth = 0.6;

    for (int i = 1; i < 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final random = Random(seed);
    final points = <Offset>[];

    for (int i = 0; i <= 140; i++) {
      final x = size.width * i / 140;
      final noise = (random.nextDouble() - 0.5) * 0.45;
      final wave = sin(i * 0.16) * 0.22 + sin(i * 0.42) * 0.14 + noise;
      final y = size.height * (0.5 - wave);
      points.add(Offset(x, y.clamp(2.0, size.height - 2.0)));
    }

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }

    final glowPaint = Paint()
      ..color = color.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, glowPaint);
    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant StaticWaveformPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.seed != seed;
}
