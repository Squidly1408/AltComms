import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum InputMethod { touch, scan, keyboard }

class ScanningSettings {
  final InputMethod inputMethod;
  final int intervalMs;

  const ScanningSettings({
    this.inputMethod = InputMethod.touch,
    this.intervalMs = 800,
  });

  ScanningSettings copyWith({InputMethod? inputMethod, int? intervalMs}) =>
      ScanningSettings(
        inputMethod: inputMethod ?? this.inputMethod,
        intervalMs: intervalMs ?? this.intervalMs,
      );
}

class ScanningSettingsNotifier extends AsyncNotifier<ScanningSettings> {
  static const _kMethod = 'scanning_input_method';
  static const _kInterval = 'scanning_interval_ms';

  @override
  Future<ScanningSettings> build() async {
    final prefs = await SharedPreferences.getInstance();
    final methodIdx = prefs.getInt(_kMethod) ?? 0;
    final intervalMs = prefs.getInt(_kInterval) ?? 800;
    return ScanningSettings(
      inputMethod: InputMethod.values[methodIdx.clamp(0, InputMethod.values.length - 1)],
      intervalMs: intervalMs.clamp(300, 3000),
    );
  }

  Future<void> setInputMethod(InputMethod method) async {
    final current = state.valueOrNull ?? const ScanningSettings();
    state = AsyncData(current.copyWith(inputMethod: method));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kMethod, method.index);
  }

  Future<void> setIntervalMs(int ms) async {
    final clamped = ms.clamp(300, 3000);
    final current = state.valueOrNull ?? const ScanningSettings();
    state = AsyncData(current.copyWith(intervalMs: clamped));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kInterval, clamped);
  }
}

final scanningSettingsProvider =
    AsyncNotifierProvider<ScanningSettingsNotifier, ScanningSettings>(
  ScanningSettingsNotifier.new,
);
