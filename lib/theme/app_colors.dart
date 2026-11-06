import 'package:flutter/material.dart';

/// Central visual design system palette for MyoVoice.
/// Futuristic healthcare and AI assistive technology dark theme.
class AppColors {
  // Primary Palette
  static const Color mainBackground = Color(0xFF061120);
  static const Color secondaryBackground = Color(0xFF0A1729);
  static const Color cardBackground = Color(0xFF111F33);
  static const Color elevatedSurface = Color(0xFF152942);
  static const Color primaryElectricBlue = Color(0xFF168CFF);
  static const Color cyanAccent = Color(0xFF16E4F5);

  // Typography & Content
  static const Color primaryText = Color(0xFFF5F8FF);
  static const Color secondaryText = Color(0xFFA2B4CC);

  // Status & Accents
  static const Color success = Color(0xFF24D6A0);
  static const Color warning = Color(0xFFFFC857);
  static const Color error = Color(0xFFFF647C);
  static const Color borders = Color(0xFF233B58);

  // Aliases for compatibility
  static const Color background = mainBackground;
  static const Color card = cardBackground;
  static const Color cardLight = elevatedSurface;
  static const Color blue = primaryElectricBlue;
  static const Color cyan = cyanAccent;
  static const Color text = primaryText;
  static const Color muted = secondaryText;
  static const Color border = borders;
  static const Color purple = Color(0xFFA855F7);
  static const Color green = success;

  /// High-contrast border variation
  static const Color borderHighContrast = Color(0xFF3E6593);
}
