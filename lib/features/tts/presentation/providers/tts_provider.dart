import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/tts_service.dart';
import '../../domain/entities/voice_settings.dart';

final ttsServiceProvider = Provider<TtsService>((_) => TtsService.instance);

final ttsStateProvider = StreamProvider<TtsState>((ref) {
  final service = ref.watch(ttsServiceProvider);
  return Stream.fromIterable([service.state]).asyncExpand((_) async* {
    yield service.state;
    await for (final _ in Stream.periodic(
      const Duration(milliseconds: 100),
    ).take(0)) {
      yield service.state;
    }
  });
});

class VoiceSettingsNotifier extends StateNotifier<VoiceSettings> {
  final TtsService _tts;

  VoiceSettingsNotifier(this._tts) : super(const VoiceSettings());

  Future<void> update(VoiceSettings settings) async {
    state = settings;
    await _tts.applySettings(settings);
  }

  Future<void> setRate(double rate) async {
    await update(state.copyWith(speechRate: rate));
  }

  Future<void> setPitch(double pitch) async {
    await update(state.copyWith(pitch: pitch));
  }

  Future<void> setVolume(double volume) async {
    await update(state.copyWith(volume: volume));
  }

  Future<void> setVoice(VoiceInfo voice) async {
    await update(state.copyWith(
      voiceId: voice.name,
      voiceName: voice.name,
      language: voice.locale,
    ));
  }

  Future<void> setLanguage(String language) async {
    await update(state.copyWith(language: language, voiceId: null));
  }
}

final voiceSettingsProvider =
    StateNotifierProvider<VoiceSettingsNotifier, VoiceSettings>((ref) {
  final tts = ref.watch(ttsServiceProvider);
  return VoiceSettingsNotifier(tts);
});

final availableVoicesProvider = FutureProvider<List<VoiceInfo>>((ref) async {
  final tts = ref.watch(ttsServiceProvider);
  return tts.getAvailableVoices();
});

final availableLanguagesProvider = FutureProvider<List<String>>((ref) async {
  final tts = ref.watch(ttsServiceProvider);
  return tts.getAvailableLanguages();
});
