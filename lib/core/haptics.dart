import 'package:flutter/services.dart';

/// Thin wrapper so haptic feedback stays consistent across the app.
class Haptics {
  const Haptics._();

  static Future<void> light() => HapticFeedback.lightImpact();
  static Future<void> medium() => HapticFeedback.mediumImpact();
  static Future<void> select() => HapticFeedback.selectionClick();
  static Future<void> success() => HapticFeedback.mediumImpact();
}
