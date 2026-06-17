import 'package:flutter/services.dart';

abstract final class AltHaptics {
  /// Light tap — symbol button press
  static Future<void> light() =>
      HapticFeedback.lightImpact();

  /// Medium tap — folder navigation, speak button
  static Future<void> medium() =>
      HapticFeedback.mediumImpact();

  /// Heavy — delete, destructive actions
  static Future<void> heavy() =>
      HapticFeedback.heavyImpact();

  /// Selection changed — switch scan highlight, list scroll
  static Future<void> selectionClick() =>
      HapticFeedback.selectionClick();

  /// Short double pulse — successful action (phrase spoken)
  static Future<void> success() async {
    await HapticFeedback.mediumImpact();
    await Future<void>.delayed(const Duration(milliseconds: 80));
    await HapticFeedback.lightImpact();
  }

  /// Triple light pulse — error / denied action
  static Future<void> errorPattern() async {
    for (var i = 0; i < 3; i++) {
      await HapticFeedback.lightImpact();
      await Future<void>.delayed(const Duration(milliseconds: 60));
    }
  }
}
