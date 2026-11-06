import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/accessibility_controller.dart';

class GlowCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? glowColor;
  final double borderRadius;
  final bool elevated;

  const GlowCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin,
    this.onTap,
    this.backgroundColor,
    this.borderColor,
    this.glowColor,
    this.borderRadius = 18,
    this.elevated = false,
  });

  @override
  Widget build(BuildContext context) {
    final a11y = AccessibilityController.instance;
    final isHighContrast = a11y.highContrast;

    final bg = backgroundColor ??
        (elevated ? AppColors.elevatedSurface : AppColors.cardBackground);
    final border = borderColor ??
        (isHighContrast ? AppColors.borderHighContrast : AppColors.borders);
    final glow = glowColor ?? AppColors.primaryElectricBlue;

    Widget innerContent = Padding(
      padding: padding,
      child: child,
    );

    if (onTap != null) {
      innerContent = InkWell(
        borderRadius: BorderRadius.circular(borderRadius),
        onTap: onTap,
        splashColor: glow.withValues(alpha: 0.15),
        highlightColor: glow.withValues(alpha: 0.08),
        child: innerContent,
      );
    }

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: border,
          width: isHighContrast ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: glow.withValues(alpha: isHighContrast ? 0.0 : 0.07),
            blurRadius: elevated ? 24 : 16,
            spreadRadius: elevated ? 2 : 0,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(borderRadius),
        clipBehavior: Clip.antiAlias,
        child: innerContent,
      ),
    );
  }
}
