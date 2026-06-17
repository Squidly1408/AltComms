import 'package:flutter/material.dart';

/// Design-token spacing scale (4px base unit).
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double base = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
  static const double huge = 64;

  // ── Semantic spacing ──────────────────────────────────────────────────────
  static const double pagePadding = base;
  static const double sectionSpacing = xl;
  static const double cardPadding = base;
  static const double symbolGridGap = sm;
  static const double symbolPaddingInner = sm;
  static const double messageBarHeight = 72.0;
  static const double messageBarChipHeight = 52.0;
  static const double messageBarHeightLarge = 96.0;
  static const double quickPhraseBarHeight = 60.0;
  static const double appBarHeight = 56.0;
  static const double breadcrumbBarHeight = 40.0;

  // ── Border radii ──────────────────────────────────────────────────────────
  static const double radiusSm = 6;
  static const double radiusMd = 10;
  static const double radiusLg = 16;
  static const double radiusXl = 24;
  static const double radiusFull = 999;

  static const BorderRadius borderRadiusSm = BorderRadius.all(Radius.circular(radiusSm));
  static const BorderRadius borderRadiusMd = BorderRadius.all(Radius.circular(radiusMd));
  static const BorderRadius borderRadiusLg = BorderRadius.all(Radius.circular(radiusLg));
  static const BorderRadius borderRadiusXl = BorderRadius.all(Radius.circular(radiusXl));
  static const BorderRadius borderRadiusFull = BorderRadius.all(Radius.circular(radiusFull));
}

/// Shorthand edge insets from the spacing scale.
abstract final class AppInsets {
  static const EdgeInsets xs = EdgeInsets.all(AppSpacing.xs);
  static const EdgeInsets sm = EdgeInsets.all(AppSpacing.sm);
  static const EdgeInsets md = EdgeInsets.all(AppSpacing.md);
  static const EdgeInsets base = EdgeInsets.all(AppSpacing.base);
  static const EdgeInsets lg = EdgeInsets.all(AppSpacing.lg);
  static const EdgeInsets xl = EdgeInsets.all(AppSpacing.xl);

  static const EdgeInsets hSm = EdgeInsets.symmetric(horizontal: AppSpacing.sm);
  static const EdgeInsets hBase = EdgeInsets.symmetric(horizontal: AppSpacing.base);
  static const EdgeInsets hXl = EdgeInsets.symmetric(horizontal: AppSpacing.xl);

  static const EdgeInsets vSm = EdgeInsets.symmetric(vertical: AppSpacing.sm);
  static const EdgeInsets vBase = EdgeInsets.symmetric(vertical: AppSpacing.base);

  static const EdgeInsets page = EdgeInsets.all(AppSpacing.pagePadding);
  static const EdgeInsets card = EdgeInsets.all(AppSpacing.cardPadding);
}
