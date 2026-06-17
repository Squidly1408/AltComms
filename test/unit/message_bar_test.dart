import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:altcomms/features/communication/presentation/providers/communication_provider.dart';
import 'package:altcomms/features/tts/data/tts_service.dart';
import 'package:altcomms/features/tts/domain/entities/voice_settings.dart';
import 'package:altcomms/features/tts/presentation/providers/tts_provider.dart';

// ── Fake TtsService ───────────────────────────────────────────────────────────
//
// TtsService is a concrete class (no interface), so we extend it and override
// the methods that would otherwise call into the flutter_tts platform channel.

class FakeTtsService extends Fake implements TtsService {
  @override
  TtsState state = TtsState.stopped;

  @override
  Future<void> speak(String text) async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> applySettings(_) async {}

  @override
  Future<List<VoiceInfo>> getAvailableVoices() async => [];

  @override
  Future<List<String>> getAvailableLanguages() async => [];
}

// ── Helpers ───────────────────────────────────────────────────────────────────

ProviderContainer _makeContainer() {
  final fakeTts = FakeTtsService();
  return ProviderContainer(
    overrides: [
      // Disable haptics and auto-speak so the notifier never touches the
      // uninitialised PreferencesStorage singleton.
      hapticsEnabledProvider.overrideWith((ref) => false),
      autoSpeakProvider.overrideWith((ref) => false),
      // Swap in the no-op TtsService so speak() never hits a platform channel.
      ttsServiceProvider.overrideWithValue(fakeTts),
    ],
  );
}

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  group('MessageBarNotifier', () {
    late ProviderContainer container;

    setUp(() {
      container = _makeContainer();
    });

    tearDown(() {
      container.dispose();
    });

    test('initial state is empty', () {
      final items = container.read(messageBarProvider);
      expect(items, isEmpty);
    });

    test('removeLast on empty list does nothing', () {
      container.read(messageBarProvider.notifier).removeLast();
      expect(container.read(messageBarProvider), isEmpty);
    });

    test('addText adds an item with matching label and speechText', () async {
      await container
          .read(messageBarProvider.notifier)
          .addText('Hello world');

      final items = container.read(messageBarProvider);
      expect(items.length, 1);
      expect(items.first.label, 'Hello world');
      expect(items.first.speechText, 'Hello world');
    });

    test('addText ignores blank strings', () async {
      await container.read(messageBarProvider.notifier).addText('   ');
      expect(container.read(messageBarProvider), isEmpty);
    });

    test('removeAt with valid index removes the correct item', () async {
      final notifier = container.read(messageBarProvider.notifier);
      await notifier.addText('First');
      await notifier.addText('Second');
      await notifier.addText('Third');

      notifier.removeAt(1); // remove 'Second'

      final items = container.read(messageBarProvider);
      expect(items.length, 2);
      expect(items[0].label, 'First');
      expect(items[1].label, 'Third');
    });

    test('removeAt with out-of-bounds index does nothing', () async {
      final notifier = container.read(messageBarProvider.notifier);
      await notifier.addText('Only item');

      notifier.removeAt(5); // out of bounds

      expect(container.read(messageBarProvider).length, 1);
    });

    test('removeLast removes the most recently added item', () async {
      final notifier = container.read(messageBarProvider.notifier);
      await notifier.addText('First');
      await notifier.addText('Second');

      notifier.removeLast();

      final items = container.read(messageBarProvider);
      expect(items.length, 1);
      expect(items.first.label, 'First');
    });

    test('clear empties the list', () async {
      final notifier = container.read(messageBarProvider.notifier);
      await notifier.addText('A');
      await notifier.addText('B');

      notifier.clear();

      expect(container.read(messageBarProvider), isEmpty);
    });

    test('fullText joins labels with spaces', () async {
      final notifier = container.read(messageBarProvider.notifier);
      await notifier.addText('I');
      await notifier.addText('want');
      await notifier.addText('water');

      expect(notifier.fullText, 'I want water');
    });

    test('isEmpty and isNotEmpty reflect state correctly', () async {
      final notifier = container.read(messageBarProvider.notifier);
      expect(notifier.isEmpty, isTrue);
      expect(notifier.isNotEmpty, isFalse);

      await notifier.addText('item');

      expect(notifier.isEmpty, isFalse);
      expect(notifier.isNotEmpty, isTrue);
    });
  });
}
