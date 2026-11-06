import 'package:flutter/material.dart';

/// Manages accessibility preferences across the application.
class AccessibilityController extends ChangeNotifier {
  static final AccessibilityController instance = AccessibilityController._internal();
  AccessibilityController._internal();

  double _textScale = 1.0;
  bool _highContrast = false;
  bool _reducedMotion = false;
  bool _largeTouchTargets = false;

  double _speechRate = 1.0;
  double _speechVolume = 0.9;
  double _speechPitch = 1.0;
  String _preferredLanguage = 'English (US)';

  double get textScale => _textScale;
  bool get highContrast => _highContrast;
  bool get reducedMotion => _reducedMotion;
  bool get largeTouchTargets => _largeTouchTargets;

  double get speechRate => _speechRate;
  double get speechVolume => _speechVolume;
  double get speechPitch => _speechPitch;
  String get preferredLanguage => _preferredLanguage;

  void setTextScale(double scale) {
    if (_textScale != scale) {
      _textScale = scale;
      notifyListeners();
    }
  }

  void setHighContrast(bool value) {
    if (_highContrast != value) {
      _highContrast = value;
      notifyListeners();
    }
  }

  void setReducedMotion(bool value) {
    if (_reducedMotion != value) {
      _reducedMotion = value;
      notifyListeners();
    }
  }

  void setLargeTouchTargets(bool value) {
    if (_largeTouchTargets != value) {
      _largeTouchTargets = value;
      notifyListeners();
    }
  }

  void setSpeechRate(double value) {
    _speechRate = value;
    notifyListeners();
  }

  void setSpeechVolume(double value) {
    _speechVolume = value;
    notifyListeners();
  }

  void setSpeechPitch(double value) {
    _speechPitch = value;
    notifyListeners();
  }

  void setPreferredLanguage(String value) {
    _preferredLanguage = value;
    notifyListeners();
  }

  void resetToDefaults() {
    _textScale = 1.0;
    _highContrast = false;
    _reducedMotion = false;
    _largeTouchTargets = false;
    _speechRate = 1.0;
    _speechVolume = 0.9;
    _speechPitch = 1.0;
    _preferredLanguage = 'English (US)';
    notifyListeners();
  }
}
