import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/accessibility_controller.dart';

/// Animated ambient lighting background shared across MyoVoice screens.
/// Features smooth, subtle floating electric blue and cyan luminous nodes.
/// Automatically pauses or stops motion when reduced-motion preference is enabled.
class AnimatedMyoBackground extends StatefulWidget {
  final Widget child;
  const AnimatedMyoBackground({super.key, required this.child});

  @override
  State<AnimatedMyoBackground> createState() => _AnimatedMyoBackgroundState();
}

class _AnimatedMyoBackgroundState extends State<AnimatedMyoBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 22),
    );

    final a11y = AccessibilityController.instance;
    if (!a11y.reducedMotion) {
      _controller.repeat();
    }

    a11y.addListener(_handleA11yChange);
  }

  void _handleA11yChange() {
    final a11y = AccessibilityController.instance;
    if (a11y.reducedMotion && _controller.isAnimating) {
      _controller.stop();
    } else if (!a11y.reducedMotion && !_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    AccessibilityController.instance.removeListener(_handleA11yChange);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: AppColors.mainBackground),
          CustomPaint(
            painter: _AmbientGlowPainter(
              progress: _controller.value,
              highContrast: AccessibilityController.instance.highContrast,
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _AmbientGlowPainter extends CustomPainter {
  final double progress;
  final bool highContrast;

  _AmbientGlowPainter({required this.progress, required this.highContrast});

  @override
  void paint(Canvas canvas, Size size) {
    if (highContrast) return; // cleaner solid contrast background

    final paint1 = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 90)
      ..color = AppColors.primaryElectricBlue.withValues(alpha: 0.13);

    final x1 = size.width * (0.20 + 0.12 * sin(progress * 2 * pi));
    final y1 = size.height * (0.16 + 0.09 * cos(progress * 2 * pi));
    canvas.drawCircle(Offset(x1, y1), size.shortestSide * 0.35, paint1);

    final paint2 = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 110)
      ..color = AppColors.cyanAccent.withValues(alpha: 0.08);

    final x2 = size.width * (0.80 + 0.10 * cos(progress * 2 * pi));
    final y2 = size.height * (0.65 + 0.12 * sin(progress * 2 * pi));
    canvas.drawCircle(Offset(x2, y2), size.shortestSide * 0.38, paint2);

    final paint3 = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 80)
      ..color = AppColors.purple.withValues(alpha: 0.06);

    final x3 = size.width * (0.45 + 0.08 * sin((progress + 0.5) * 2 * pi));
    final y3 = size.height * (0.88 + 0.06 * cos((progress + 0.5) * 2 * pi));
    canvas.drawCircle(Offset(x3, y3), size.shortestSide * 0.25, paint3);
  }

  @override
  bool shouldRepaint(covariant _AmbientGlowPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.highContrast != highContrast;
}
