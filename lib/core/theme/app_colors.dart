import 'package:flutter/material.dart';

/// Central colour palette for AltComms.
/// All colours are WCAG 2.2 checked. Semantic colours map to the active scheme.
abstract final class AppColors {
  // ── Brand (monochromatic identity — matches the black/white app icon) ─────
  static const brandPrimary = Color(0xFF1A1A2E); // Deep midnight
  static const brandPrimaryLight = Color(0xFF2A2A45); // Lighter midnight
  static const brandPrimaryDark = Color(0xFF0D0D1E); // Near-black
  static const brandAccent = Color(0xFF4F46E5); // Indigo 600

  // ── Neutral ───────────────────────────────────────────────────────────────
  static const neutral50 = Color(0xFFFAFAFA);
  static const neutral100 = Color(0xFFF5F5F5);
  static const neutral200 = Color(0xFFEEEEEE);
  static const neutral300 = Color(0xFFE0E0E0);
  static const neutral400 = Color(0xFFBDBDBD);
  static const neutral500 = Color(0xFF9E9E9E);
  static const neutral600 = Color(0xFF757575);
  static const neutral700 = Color(0xFF616161);
  static const neutral800 = Color(0xFF424242);
  static const neutral900 = Color(0xFF212121);

  // ── Semantic ──────────────────────────────────────────────────────────────
  static const success = Color(0xFF2E7D32); // Green 800
  static const successLight = Color(0xFF43A047); // Green 600
  static const successSurface = Color(0xFFE8F5E9);
  static const warning = Color(0xFFE65100); // Orange 900
  static const warningLight = Color(0xFFF57C00); // Orange 700
  static const warningSurface = Color(0xFFFFF3E0);
  static const error = Color(0xFFC62828); // Red 800
  static const errorLight = Color(0xFFE53935); // Red 600
  static const errorSurface = Color(0xFFFFEBEE);
  static const info = Color(0xFF01579B); // Light Blue 900

  // ── Symbol category colours (AAC standard colour coding) ──────────────────
  /// People / pronouns (yellow — Fitzgerald Key)
  static const categoryPeople = Color(0xFFF9A825);
  static const categoryPeopleText = Color(0xFF212121);

  /// Verbs / actions (green)
  static const categoryVerbs = Color(0xFF2E7D32);
  static const categoryVerbsText = Color(0xFFFFFFFF);

  /// Descriptives / adjectives (blue)
  static const categoryDescriptives = Color(0xFF1565C0);
  static const categoryDescriptivesText = Color(0xFFFFFFFF);

  /// Nouns (orange)
  static const categoryNouns = Color(0xFFE65100);
  static const categoryNounsText = Color(0xFFFFFFFF);

  /// Social / phrases (purple)
  static const categorySocial = Color(0xFF6A1B9A);
  static const categorySocialText = Color(0xFFFFFFFF);

  /// Questions (pink)
  static const categoryQuestions = Color(0xFFAD1457);
  static const categoryQuestionsText = Color(0xFFFFFFFF);

  /// Misc / other (teal)
  static const categoryMisc = Color(0xFF00695C);
  static const categoryMiscText = Color(0xFFFFFFFF);

  // ── Message bar ───────────────────────────────────────────────────────────
  static const messageBarBackground = Color(0xFF0E0E22); // Near-black midnight
  static const messageBarChip = Color(0xFF1C1C3A);
  static const messageBarChipText = Color(0xFFFFFFFF);
  static const speakButton = Color(0xFF2E7D32);
  static const speakButtonText = Color(0xFFFFFFFF);

  // ── High Contrast ─────────────────────────────────────────────────────────
  static const hcBackground = Color(0xFF000000);
  static const hcSurface = Color(0xFF1A1A1A);
  static const hcPrimary = Color(0xFFFFFF00); // Yellow on black
  static const hcOnPrimary = Color(0xFF000000);
  static const hcText = Color(0xFFFFFFFF);
  static const hcBorder = Color(0xFFFFFF00);

  // ── Calm Mode ─────────────────────────────────────────────────────────────
  static const calmBackground = Color(0xFFF8F6F0);
  static const calmSurface = Color(0xFFEFEDE6);
  static const calmPrimary = Color(0xFF5D7A6E); // Muted sage green
  static const calmText = Color(0xFF3A3530);
  static const calmBorder = Color(0xFFB8B0A0);
}

/// Semantic colour scheme — use these throughout the UI.
/// Resolved from the active theme; never hardcode raw colours in widgets.
extension AppColorsScheme on ColorScheme {
  Color get messageBarBg => brightness == Brightness.dark
      ? const Color(0xFF0A0A1A)
      : AppColors.messageBarBackground;

  Color get symbolDefaultBg => brightness == Brightness.dark
      ? AppColors.neutral800
      : AppColors.neutral100;

  Color get gridBackground => brightness == Brightness.dark
      ? const Color(0xFF1A1A2E)
      : AppColors.neutral200;
}
