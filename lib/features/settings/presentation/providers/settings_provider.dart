import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/preferences_storage.dart';
import '../../../../core/theme/app_theme.dart';

// ── Theme mode ─────────────────────────────────────────────────────────────

/// 0=system, 1=light, 2=dark, 3=highContrast, 4=calm
class ThemeModeNotifier extends StateNotifier<int> {
  final PreferencesStorage _prefs;

  ThemeModeNotifier(this._prefs) : super(_prefs.themeMode);

  Future<void> set(int mode) async {
    state = mode;
    await _prefs.setThemeMode(mode);
  }
}

final themeModeIndexProvider =
    StateNotifierProvider<ThemeModeNotifier, int>((ref) {
  return ThemeModeNotifier(PreferencesStorage.instance);
});

/// Resolves the active ThemeData from the stored index + system brightness.
final resolvedThemeProvider = Provider.family<ThemeData, Brightness>((ref, systemBrightness) {
  final idx = ref.watch(themeModeIndexProvider);
  final dyslexia = ref.watch(dyslexiaFontProvider);

  return switch (idx) {
    1 => AppTheme.light(dyslexiaFont: dyslexia),
    2 => AppTheme.dark(dyslexiaFont: dyslexia),
    3 => AppTheme.highContrast(dyslexiaFont: dyslexia),
    4 => AppTheme.calm(dyslexiaFont: dyslexia),
    // 0 = follow system
    _ => systemBrightness == Brightness.dark
        ? AppTheme.dark(dyslexiaFont: dyslexia)
        : AppTheme.light(dyslexiaFont: dyslexia),
  };
});

final themeModeProvider = Provider<ThemeMode>((ref) {
  final idx = ref.watch(themeModeIndexProvider);
  return switch (idx) {
    1 => ThemeMode.light,
    2 => ThemeMode.dark,
    3 => ThemeMode.dark,   // high-contrast uses dark mode scaffold
    4 => ThemeMode.light,  // calm uses light mode scaffold
    _ => ThemeMode.system,
  };
});

// ── Font scale ─────────────────────────────────────────────────────────────

class FontScaleNotifier extends StateNotifier<double> {
  final PreferencesStorage _prefs;

  FontScaleNotifier(this._prefs) : super(_prefs.fontScale);

  Future<void> set(double scale) async {
    state = scale;
    await _prefs.setFontScale(scale);
  }
}

final fontScaleProvider =
    StateNotifierProvider<FontScaleNotifier, double>((ref) {
  return FontScaleNotifier(PreferencesStorage.instance);
});

// ── Accessibility toggles ──────────────────────────────────────────────────

class ReducedMotionNotifier extends StateNotifier<bool> {
  final PreferencesStorage _prefs;

  ReducedMotionNotifier(this._prefs) : super(_prefs.reducedMotion);

  Future<void> set(bool value) async {
    state = value;
    await _prefs.setReducedMotion(value);
  }
}

final reducedMotionProvider =
    StateNotifierProvider<ReducedMotionNotifier, bool>((ref) {
  return ReducedMotionNotifier(PreferencesStorage.instance);
});

final dyslexiaFontProvider = StateProvider<bool>((_) => false);

class AutoSpeakSettingNotifier extends StateNotifier<bool> {
  final PreferencesStorage _prefs;

  AutoSpeakSettingNotifier(this._prefs) : super(_prefs.autoSpeak);

  Future<void> set(bool value) async {
    state = value;
    await _prefs.setAutoSpeak(value);
  }
}

final autoSpeakSettingProvider =
    StateNotifierProvider<AutoSpeakSettingNotifier, bool>((ref) {
  return AutoSpeakSettingNotifier(PreferencesStorage.instance);
});

class HapticsSettingNotifier extends StateNotifier<bool> {
  final PreferencesStorage _prefs;

  HapticsSettingNotifier(this._prefs) : super(_prefs.hapticsEnabled);

  Future<void> set(bool value) async {
    state = value;
    await _prefs.setHapticsEnabled(value);
  }
}

final hapticsSettingProvider =
    StateNotifierProvider<HapticsSettingNotifier, bool>((ref) {
  return HapticsSettingNotifier(PreferencesStorage.instance);
});
