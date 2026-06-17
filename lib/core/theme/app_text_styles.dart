import 'package:flutter/material.dart';

/// Typography system for AltComms.
/// Uses Material 3 typescale with AAC-specific overrides.
/// All sizes are relative to the user's fontScale setting (applied in AltCommsApp).
abstract final class AppTextStyles {
  static const String _fontFamily = 'Roboto'; // Falls back to system sans-serif

  // ── Display ───────────────────────────────────────────────────────────────
  static const displayLarge = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 57,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.25,
    height: 1.12,
  );

  static const displayMedium = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 45,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    height: 1.16,
  );

  // ── Headline ──────────────────────────────────────────────────────────────
  static const headlineLarge = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 32,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.25,
  );

  static const headlineMedium = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 28,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.29,
  );

  static const headlineSmall = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.33,
  );

  // ── Title ─────────────────────────────────────────────────────────────────
  static const titleLarge = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.27,
  );

  static const titleMedium = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.15,
    height: 1.50,
  );

  static const titleSmall = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
    height: 1.43,
  );

  // ── Body ──────────────────────────────────────────────────────────────────
  static const bodyLarge = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.5,
    height: 1.50,
  );

  static const bodyMedium = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.25,
    height: 1.43,
  );

  static const bodySmall = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.4,
    height: 1.33,
  );

  // ── Label ─────────────────────────────────────────────────────────────────
  static const labelLarge = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
    height: 1.43,
  );

  static const labelMedium = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.5,
    height: 1.33,
  );

  static const labelSmall = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.5,
    height: 1.45,
  );

  // ── AAC Symbol Labels ─────────────────────────────────────────────────────
  /// Used on symbol buttons; bold for legibility at small sizes.
  static const symbolLabel = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.1,
    height: 1.2,
  );

  static const symbolLabelLarge = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    height: 1.2,
  );

  static const symbolLabelSmall = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    height: 1.1,
  );

  // ── Message Bar ───────────────────────────────────────────────────────────
  static const messageChip = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.1,
    height: 1.2,
  );

  // ── Dyslexia font variant ─────────────────────────────────────────────────
  /// Overrides fontFamily when user has dyslexia font enabled.
  static TextStyle withDyslexiaFont(TextStyle base) =>
      base.copyWith(fontFamily: 'OpenDyslexic');
}

/// Builds the full M3 TextTheme from [AppTextStyles].
TextTheme buildTextTheme({bool dyslexiaFont = false}) {
  TextStyle apply(TextStyle s) =>
      dyslexiaFont ? AppTextStyles.withDyslexiaFont(s) : s;

  return TextTheme(
    displayLarge: apply(AppTextStyles.displayLarge),
    displayMedium: apply(AppTextStyles.displayMedium),
    headlineLarge: apply(AppTextStyles.headlineLarge),
    headlineMedium: apply(AppTextStyles.headlineMedium),
    headlineSmall: apply(AppTextStyles.headlineSmall),
    titleLarge: apply(AppTextStyles.titleLarge),
    titleMedium: apply(AppTextStyles.titleMedium),
    titleSmall: apply(AppTextStyles.titleSmall),
    bodyLarge: apply(AppTextStyles.bodyLarge),
    bodyMedium: apply(AppTextStyles.bodyMedium),
    bodySmall: apply(AppTextStyles.bodySmall),
    labelLarge: apply(AppTextStyles.labelLarge),
    labelMedium: apply(AppTextStyles.labelMedium),
    labelSmall: apply(AppTextStyles.labelSmall),
  );
}
