import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/storage/preferences_storage.dart';
import '../../../../core/utils/haptics.dart';
import '../../../boards/domain/entities/symbol.dart';
import '../../../communication/domain/entities/message_item.dart';
import '../../../tts/presentation/providers/tts_provider.dart';

// ── App-level preferences ──────────────────────────────────────────────────

final autoSpeakProvider = StateProvider<bool>((ref) {
  return PreferencesStorage.instance.autoSpeak;
});

final hapticsEnabledProvider = StateProvider<bool>((ref) {
  return PreferencesStorage.instance.hapticsEnabled;
});

// ── Message bar state ──────────────────────────────────────────────────────

class MessageBarNotifier extends StateNotifier<List<MessageItem>> {
  final Ref _ref;
  final _uuid = const Uuid();

  MessageBarNotifier(this._ref) : super([]);

  Future<void> addSymbol(Symbol symbol) async {
    if (state.length >= kMessageBarMaxItems) return;

    final item = MessageItem(
      id: _uuid.v4(),
      label: symbol.label,
      speechText: symbol.speechText,
      imagePath: symbol.imagePath,
      imageUrl: symbol.imageUrl,
      symbolId: symbol.id,
      addedAt: DateTime.now(),
    );

    state = [...state, item];

    if (_ref.read(hapticsEnabledProvider)) {
      await AltHaptics.light();
    }

    if (_ref.read(autoSpeakProvider)) {
      await _ref.read(ttsServiceProvider).speak(item.speechText);
    }
  }

  Future<void> addText(String text) async {
    if (text.trim().isEmpty) return;
    if (state.length >= kMessageBarMaxItems) return;

    final item = MessageItem(
      id: _uuid.v4(),
      label: text,
      speechText: text,
      addedAt: DateTime.now(),
    );

    state = [...state, item];
  }

  void removeAt(int index) {
    final items = [...state];
    if (index >= 0 && index < items.length) {
      items.removeAt(index);
      state = items;
    }
  }

  void removeLast() {
    if (state.isEmpty) return;
    state = state.sublist(0, state.length - 1);
  }

  void clear() {
    state = [];
  }

  Future<void> speakAll() async {
    if (state.isEmpty) return;

    final text = state.map((i) => i.speechText).join(' ');
    final tts = _ref.read(ttsServiceProvider);

    if (_ref.read(hapticsEnabledProvider)) {
      await AltHaptics.success();
    }

    await tts.speak(text);
  }

  String get fullText => state.map((i) => i.label).join(' ');

  bool get isEmpty => state.isEmpty;
  bool get isNotEmpty => state.isNotEmpty;
}

final messageBarProvider =
    StateNotifierProvider<MessageBarNotifier, List<MessageItem>>((ref) {
  return MessageBarNotifier(ref);
});

// ── Settings toggles ───────────────────────────────────────────────────────

final scanEnabledProvider = StateProvider<bool>((ref) {
  return PreferencesStorage.instance.scanEnabled;
});
