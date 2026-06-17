import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../../core/utils/logger.dart';
import '../domain/entities/voice_settings.dart';

enum TtsState { stopped, playing, paused, continued }

class TtsService {
  TtsService._();
  static final TtsService instance = TtsService._();

  final FlutterTts _tts = FlutterTts();
  TtsState state = TtsState.stopped;
  VoiceSettings _settings = const VoiceSettings();

  final ValueNotifier<TtsState> stateNotifier = ValueNotifier(TtsState.stopped);

  Future<void> init() async {
    await _applySettings(_settings);

    _tts.setStartHandler(() {
      state = TtsState.playing;
      stateNotifier.value = TtsState.playing;
    });

    _tts.setCompletionHandler(() {
      state = TtsState.stopped;
      stateNotifier.value = TtsState.stopped;
    });

    _tts.setCancelHandler(() {
      state = TtsState.stopped;
      stateNotifier.value = TtsState.stopped;
    });

    _tts.setErrorHandler((msg) {
      state = TtsState.stopped;
      stateNotifier.value = TtsState.stopped;
      AppLogger.error('TTS error: $msg');
    });

    if (!kIsWeb) {
      if (Platform.isAndroid) {
        await _tts.setQueueMode(1); // flush on new utterance
      }
    }

    AppLogger.info('TTS service initialised.');
  }

  Future<void> speak(String text) async {
    if (text.trim().isEmpty) return;

    if (state == TtsState.playing) {
      await stop();
    }

    await _tts.speak(text);
  }

  Future<void> stop() async {
    await _tts.stop();
    state = TtsState.stopped;
    stateNotifier.value = TtsState.stopped;
  }

  Future<void> pause() async {
    if (!kIsWeb && Platform.isIOS) {
      await _tts.pause();
      state = TtsState.paused;
      stateNotifier.value = TtsState.paused;
    }
  }

  Future<void> applySettings(VoiceSettings settings) async {
    _settings = settings;
    await _applySettings(settings);
  }

  Future<void> _applySettings(VoiceSettings settings) async {
    await _tts.setSpeechRate(settings.speechRate.clamp(0.0, 1.0));
    await _tts.setPitch(settings.pitch.clamp(0.5, 2.0));
    await _tts.setVolume(settings.volume.clamp(0.0, 1.0));

    if (settings.language.isNotEmpty) {
      await _tts.setLanguage(settings.language);
    }

    if (settings.voiceId != null && settings.voiceId!.isNotEmpty) {
      await _tts.setVoice({
        'name': settings.voiceName ?? settings.voiceId!,
        'locale': settings.language,
      });
    }
  }

  Future<List<VoiceInfo>> getAvailableVoices() async {
    try {
      final raw = await _tts.getVoices;
      if (raw == null) return [];

      final voices = (raw as List)
          .map((v) {
            final map = v as Map;
            return VoiceInfo(
              name: map['name']?.toString() ?? '',
              locale: map['locale']?.toString() ?? '',
              isNetworkConnectionRequired:
                  (map['networkConnectionRequired'] as bool?) ?? false,
            );
          })
          .where((v) => v.name.isNotEmpty)
          .toList()
        ..sort((a, b) => a.locale.compareTo(b.locale));

      return voices;
    } catch (e) {
      AppLogger.warning('Could not load voices: $e');
      return [];
    }
  }

  Future<List<String>> getAvailableLanguages() async {
    try {
      final raw = await _tts.getLanguages;
      if (raw == null) return [];
      return (raw as List).map((l) => l.toString()).toList()..sort();
    } catch (e) {
      AppLogger.warning('Could not load languages: $e');
      return [];
    }
  }

  Future<void> dispose() async {
    await stop();
    stateNotifier.dispose();
  }
}
