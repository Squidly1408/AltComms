import 'package:equatable/equatable.dart';

class VoiceSettings extends Equatable {
  final String? voiceId;
  final String? voiceName;
  final String language;
  final double speechRate;
  final double pitch;
  final double volume;

  const VoiceSettings({
    this.voiceId,
    this.voiceName,
    this.language = 'en-AU',
    this.speechRate = 0.5,
    this.pitch = 1.0,
    this.volume = 1.0,
  });

  VoiceSettings copyWith({
    String? voiceId,
    String? voiceName,
    String? language,
    double? speechRate,
    double? pitch,
    double? volume,
  }) =>
      VoiceSettings(
        voiceId: voiceId ?? this.voiceId,
        voiceName: voiceName ?? this.voiceName,
        language: language ?? this.language,
        speechRate: speechRate ?? this.speechRate,
        pitch: pitch ?? this.pitch,
        volume: volume ?? this.volume,
      );

  @override
  List<Object?> get props => [voiceId, language, speechRate, pitch, volume];
}

class VoiceInfo extends Equatable {
  final String name;
  final String locale;
  final bool isNetworkConnectionRequired;

  const VoiceInfo({
    required this.name,
    required this.locale,
    required this.isNetworkConnectionRequired,
  });

  @override
  List<Object?> get props => [name, locale];
}
