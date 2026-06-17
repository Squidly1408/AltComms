import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';
import '../utils/logger.dart';

/// Thin wrapper around SharedPreferences with typed accessors for all
/// app-level preferences (not profile-specific, not sensitive).
class PreferencesStorage {
  PreferencesStorage._();
  static final PreferencesStorage instance = PreferencesStorage._();

  late SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    AppLogger.info('Preferences storage initialised.');
  }

  // ── Active Profile ─────────────────────────────────────────────────────────
  int? get activeProfileId => _prefs.getInt(kPrefKeyActiveProfileId);
  Future<void> setActiveProfileId(int id) =>
      _prefs.setInt(kPrefKeyActiveProfileId, id);
  Future<void> clearActiveProfileId() =>
      _prefs.remove(kPrefKeyActiveProfileId);

  // ── Onboarding ─────────────────────────────────────────────────────────────
  bool get onboardingComplete =>
      _prefs.getBool(kPrefKeyOnboardingComplete) ?? false;
  Future<void> setOnboardingComplete() =>
      _prefs.setBool(kPrefKeyOnboardingComplete, true);

  // ── Theme ──────────────────────────────────────────────────────────────────
  /// 0=system, 1=light, 2=dark, 3=highContrast, 4=calm
  int get themeMode => _prefs.getInt(kPrefKeyThemeMode) ?? 0;
  Future<void> setThemeMode(int mode) =>
      _prefs.setInt(kPrefKeyThemeMode, mode);

  // ── Accessibility ─────────────────────────────────────────────────────────
  double get fontScale =>
      _prefs.getDouble(kPrefKeyFontScale) ?? kDefaultFontScale;
  Future<void> setFontScale(double scale) =>
      _prefs.setDouble(kPrefKeyFontScale, scale);

  bool get reducedMotion =>
      _prefs.getBool(kPrefKeyReducedMotion) ?? false;
  Future<void> setReducedMotion(bool value) =>
      _prefs.setBool(kPrefKeyReducedMotion, value);

  bool get hapticsEnabled =>
      _prefs.getBool(kPrefKeyHapticsEnabled) ?? true;
  Future<void> setHapticsEnabled(bool value) =>
      _prefs.setBool(kPrefKeyHapticsEnabled, value);

  bool get soundEnabled =>
      _prefs.getBool(kPrefKeySoundEnabled) ?? true;
  Future<void> setSoundEnabled(bool value) =>
      _prefs.setBool(kPrefKeySoundEnabled, value);

  // ── Communication Behaviour ────────────────────────────────────────────────
  bool get autoSpeak =>
      _prefs.getBool(kPrefKeyAutoSpeak) ?? false;
  Future<void> setAutoSpeak(bool value) =>
      _prefs.setBool(kPrefKeyAutoSpeak, value);

  // ── Switch Scanning ────────────────────────────────────────────────────────
  bool get scanEnabled =>
      _prefs.getBool(kPrefKeyScanEnabled) ?? false;
  Future<void> setScanEnabled(bool value) =>
      _prefs.setBool(kPrefKeyScanEnabled, value);

  int get scanIntervalMs =>
      _prefs.getInt(kPrefKeyScanIntervalMs) ?? kScanHighlightDurationMs;
  Future<void> setScanIntervalMs(int ms) =>
      _prefs.setInt(kPrefKeyScanIntervalMs, ms);

  // ── Generic ────────────────────────────────────────────────────────────────
  Future<void> clearAll() => _prefs.clear();
}
