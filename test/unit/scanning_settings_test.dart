import 'package:flutter_test/flutter_test.dart';
import 'package:altcomms/features/settings/presentation/providers/scanning_provider.dart';

void main() {
  group('ScanningSettings', () {
    test('defaults to touch input and 800 ms interval', () {
      const settings = ScanningSettings();
      expect(settings.inputMethod, InputMethod.touch);
      expect(settings.intervalMs, 800);
    });

    test('copyWith overrides individual fields', () {
      const settings = ScanningSettings();
      final updated = settings.copyWith(
        inputMethod: InputMethod.scan,
        intervalMs: 1200,
      );
      expect(updated.inputMethod, InputMethod.scan);
      expect(updated.intervalMs, 1200);
    });

    test('copyWith preserves unchanged fields', () {
      const settings = ScanningSettings(
        inputMethod: InputMethod.scan,
        intervalMs: 1000,
      );
      final updated = settings.copyWith(intervalMs: 500);
      expect(updated.inputMethod, InputMethod.scan);
      expect(updated.intervalMs, 500);
    });

    test('copyWith with no arguments returns equivalent object', () {
      const settings = ScanningSettings(
        inputMethod: InputMethod.keyboard,
        intervalMs: 600,
      );
      final copy = settings.copyWith();
      expect(copy.inputMethod, settings.inputMethod);
      expect(copy.intervalMs, settings.intervalMs);
    });

    test('all InputMethod enum values are distinct', () {
      expect(InputMethod.values.toSet().length, InputMethod.values.length);
    });
  });
}
