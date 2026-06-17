import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';
import 'app_text_styles.dart';

enum AltCommsThemeVariant { standard, highContrast, calm }

abstract final class AppTheme {
  // ── Light ──────────────────────────────────────────────────────────────────
  static ThemeData light({bool dyslexiaFont = false}) => _build(
        brightness: Brightness.light,
        colorScheme: const ColorScheme.light(
          primary: AppColors.brandPrimary,
          onPrimary: Colors.white,
          primaryContainer: Color(0xFFE8E8F8),
          onPrimaryContainer: Color(0xFF0D0D1E),
          secondary: AppColors.brandAccent,
          onSecondary: Colors.white,
          secondaryContainer: Color(0xFFEEF0FF),
          onSecondaryContainer: Color(0xFF1A1040),
          tertiary: AppColors.success,
          onTertiary: Colors.white,
          error: AppColors.error,
          onError: Colors.white,
          errorContainer: AppColors.errorSurface,
          onErrorContainer: AppColors.error,
          surface: Colors.white,
          onSurface: AppColors.neutral900,
          surfaceContainerHighest: AppColors.neutral100,
          outline: AppColors.neutral400,
          outlineVariant: AppColors.neutral300,
        ),
        dyslexiaFont: dyslexiaFont,
      );

  // ── Dark ──────────────────────────────────────────────────────────────────
  static ThemeData dark({bool dyslexiaFont = false}) => _build(
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFA5B4FC),
          onPrimary: Color(0xFF1A1A2E),
          primaryContainer: Color(0xFF2D2D4A),
          onPrimaryContainer: Color(0xFFE0E0FF),
          secondary: Color(0xFFC4BFFB),
          onSecondary: Color(0xFF1A1040),
          secondaryContainer: Color(0xFF2A2252),
          onSecondaryContainer: Color(0xFFE8E4FF),
          tertiary: Color(0xFF6DBF71),
          onTertiary: Color(0xFF003910),
          error: Color(0xFFFFB4AB),
          onError: Color(0xFF690005),
          errorContainer: Color(0xFF93000A),
          onErrorContainer: Color(0xFFFFDAD6),
          surface: Color(0xFF0D0D1E),
          onSurface: Color(0xFFE4E4F0),
          surfaceContainerHighest: Color(0xFF1A1A30),
          outline: Color(0xFF8080A8),
          outlineVariant: Color(0xFF38384E),
        ),
        dyslexiaFont: dyslexiaFont,
      );

  // ── High Contrast ─────────────────────────────────────────────────────────
  static ThemeData highContrast({bool dyslexiaFont = false}) => _build(
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.hcPrimary,
          onPrimary: AppColors.hcOnPrimary,
          primaryContainer: AppColors.hcSurface,
          onPrimaryContainer: AppColors.hcText,
          secondary: AppColors.hcPrimary,
          onSecondary: AppColors.hcOnPrimary,
          secondaryContainer: AppColors.hcSurface,
          onSecondaryContainer: AppColors.hcText,
          tertiary: AppColors.hcPrimary,
          onTertiary: AppColors.hcOnPrimary,
          error: Color(0xFFFF4444),
          onError: AppColors.hcBackground,
          errorContainer: Color(0xFF3D0000),
          onErrorContainer: Color(0xFFFF4444),
          surface: AppColors.hcBackground,
          onSurface: AppColors.hcText,
          surfaceContainerHighest: AppColors.hcSurface,
          outline: AppColors.hcBorder,
          outlineVariant: AppColors.hcBorder,
        ),
        dyslexiaFont: dyslexiaFont,
      );

  // ── Calm ──────────────────────────────────────────────────────────────────
  static ThemeData calm({bool dyslexiaFont = false}) => _build(
        brightness: Brightness.light,
        colorScheme: ColorScheme.light(
          primary: AppColors.calmPrimary,
          onPrimary: Colors.white,
          primaryContainer: AppColors.calmSurface,
          onPrimaryContainer: AppColors.calmText,
          secondary: const Color(0xFF7B9E87),
          onSecondary: Colors.white,
          secondaryContainer: const Color(0xFFE0EDE3),
          onSecondaryContainer: AppColors.calmText,
          tertiary: const Color(0xFF8E7B5A),
          onTertiary: Colors.white,
          error: AppColors.errorLight,
          onError: Colors.white,
          errorContainer: AppColors.errorSurface,
          onErrorContainer: AppColors.error,
          surface: AppColors.calmBackground,
          onSurface: AppColors.calmText,
          surfaceContainerHighest: AppColors.calmSurface,
          outline: AppColors.calmBorder,
          outlineVariant: AppColors.calmBorder,
        ),
        dyslexiaFont: dyslexiaFont,
      );

  // ── Builder ───────────────────────────────────────────────────────────────
  static ThemeData _build({
    required Brightness brightness,
    required ColorScheme colorScheme,
    bool dyslexiaFont = false,
  }) {
    final textTheme = buildTextTheme(dyslexiaFont: dyslexiaFont);
    final isDark = brightness == Brightness.dark;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: colorScheme.surface,

      // App Bar
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 2,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),

      // Card
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
        color: colorScheme.surface,
        margin: EdgeInsets.zero,
      ),

      // Chip
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        side: BorderSide(color: colorScheme.outlineVariant),
        labelStyle: textTheme.labelMedium,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),

      // Elevated Button
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(88, 48),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: textTheme.labelLarge,
          elevation: 0,
        ),
      ),

      // Filled Button
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(88, 48),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: textTheme.labelLarge,
        ),
      ),

      // Text Button
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: textTheme.labelLarge,
        ),
      ),

      // Icon Button
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),

      // Input
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.error, width: 1.5),
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(color: colorScheme.onSurface),
        hintStyle: textTheme.bodyMedium?.copyWith(color: colorScheme.outline),
      ),

      // List Tile
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        minLeadingWidth: 24,
        minVerticalPadding: 12,
      ),

      // Divider
      dividerTheme: DividerThemeData(
        thickness: 1,
        color: colorScheme.outlineVariant,
        space: 1,
      ),

      // Bottom Sheet
      bottomSheetTheme: const BottomSheetThemeData(
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),

      // Dialog
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: textTheme.headlineSmall?.copyWith(
          color: colorScheme.onSurface,
        ),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurface,
        ),
      ),

      // Switch
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return colorScheme.onPrimary;
          return colorScheme.outline;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return colorScheme.primary;
          return colorScheme.surfaceContainerHighest;
        }),
      ),

      // Slider
      sliderTheme: SliderThemeData(
        trackHeight: 6,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 24),
      ),

      // Progress indicator
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colorScheme.primary,
        circularTrackColor: colorScheme.surfaceContainerHighest,
        linearTrackColor: colorScheme.surfaceContainerHighest,
      ),

      // FAB
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 2,
        highlightElevation: 4,
      ),
    );
  }
}
