import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/accessibility_controller.dart';

class MyoVoiceLogo extends StatefulWidget {
  final double size;
  final bool showText;
  final bool animated;

  const MyoVoiceLogo({
    super.key,
    this.size = 80,
    this.showText = true,
    this.animated = true,
  });

  @override
  State<MyoVoiceLogo> createState() => _MyoVoiceLogoState();
}

class _MyoVoiceLogoState extends State<MyoVoiceLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    if (widget.animated && !AccessibilityController.instance.reducedMotion) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) {
            final pulse = widget.animated && !AccessibilityController.instance.reducedMotion
                ? _pulseController.value
                : 0.0;
            return Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.primaryElectricBlue, AppColors.cyanAccent],
                ),
                borderRadius: BorderRadius.circular(widget.size * 0.32),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryElectricBlue.withValues(alpha: 0.35 + 0.25 * pulse),
                    blurRadius: 16 + 12 * pulse,
                    spreadRadius: 1 + 2 * pulse,
                  ),
                  BoxShadow(
                    color: AppColors.cyanAccent.withValues(alpha: 0.20 + 0.15 * pulse),
                    blurRadius: 28 + 8 * pulse,
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Subtle inner ring
                  Container(
                    width: widget.size * 0.74,
                    height: widget.size * 0.74,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.25),
                        width: 1.5,
                      ),
                    ),
                  ),
                  // Sound wave symbol bars
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _WaveBar(height: widget.size * 0.28, phase: 0.1, pulse: pulse),
                      SizedBox(width: widget.size * 0.05),
                      _WaveBar(height: widget.size * 0.44, phase: 0.4, pulse: pulse),
                      SizedBox(width: widget.size * 0.05),
                      _WaveBar(height: widget.size * 0.62, phase: 0.8, pulse: pulse),
                      SizedBox(width: widget.size * 0.05),
                      _WaveBar(height: widget.size * 0.40, phase: 0.3, pulse: pulse),
                      SizedBox(width: widget.size * 0.05),
                      _WaveBar(height: widget.size * 0.22, phase: 0.6, pulse: pulse),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
        if (widget.showText) ...[
          const SizedBox(height: 18),
          const Text(
            'MyoVoice',
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'YOUR VOICE, YOUR WORDS',
            style: TextStyle(
              color: AppColors.cyanAccent,
              fontSize: 12,
              letterSpacing: 3.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.elevatedSurface.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.borders.withValues(alpha: 0.6)),
            ),
            child: const Text(
              'AI-powered assistive communication',
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _WaveBar extends StatelessWidget {
  final double height;
  final double phase;
  final double pulse;

  const _WaveBar({
    required this.height,
    required this.phase,
    required this.pulse,
  });

  @override
  Widget build(BuildContext context) {
    final animatedHeight = height * (0.85 + 0.3 * sin((pulse + phase) * 2 * pi));
    return Container(
      width: 4.5,
      height: animatedHeight,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(3),
        boxShadow: [
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.6),
            blurRadius: 4,
          ),
        ],
      ),
    );
  }
}
