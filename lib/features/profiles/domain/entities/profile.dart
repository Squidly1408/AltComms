import 'package:equatable/equatable.dart';

import '../../../../core/database/daos/profiles_dao.dart';
import 'profile_settings.dart';

export 'profile_settings.dart';

enum ProfileType { child, adult, therapist, parent, teacher }

enum AccessMethod { touch, switchScan, keyboard, eyeTracking, headTracking }

enum ProfileColorScheme { standard, highContrast, calm, custom }

class Profile extends Equatable {
  final int id;
  final String uuid;
  final String name;
  final ProfileType type;
  final String language;
  final String? voiceId;
  final String? avatarPath;
  final ProfileColorScheme colorScheme;
  final double fontScale;
  final AccessMethod accessMethod;
  final bool isActive;
  final ProfileSettings settings;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Profile({
    required this.id,
    required this.uuid,
    required this.name,
    required this.type,
    required this.language,
    this.voiceId,
    this.avatarPath,
    required this.colorScheme,
    required this.fontScale,
    required this.accessMethod,
    required this.isActive,
    this.settings = ProfileSettings.defaults,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Profile.fromRow(ProfileRow row) => Profile(
        id: row.id,
        uuid: row.uuid,
        name: row.name,
        type: ProfileType.values.firstWhere(
          (e) => e.name == row.type,
          orElse: () => ProfileType.adult,
        ),
        language: row.language,
        voiceId: row.voiceId,
        avatarPath: row.avatarPath,
        colorScheme: ProfileColorScheme.values[row.colorScheme.clamp(
          0,
          ProfileColorScheme.values.length - 1,
        )],
        fontScale: row.fontScale,
        accessMethod: AccessMethod.values.firstWhere(
          (e) => e.name == row.accessMethod,
          orElse: () => AccessMethod.touch,
        ),
        isActive: row.isActive,
        settings: ProfileSettings.fromJson(row.settingsJson),
        createdAt: row.createdAt,
        updatedAt: row.updatedAt,
      );

  ProfileRow toRow() => ProfileRow(
        id: id,
        uuid: uuid,
        name: name,
        type: type.name,
        language: language,
        voiceId: voiceId,
        avatarPath: avatarPath,
        colorScheme: colorScheme.index,
        fontScale: fontScale,
        accessMethod: accessMethod.name,
        isActive: isActive,
        settingsJson: settings.toJson(),
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

  Profile copyWith({
    String? name,
    ProfileType? type,
    String? language,
    String? voiceId,
    String? avatarPath,
    ProfileColorScheme? colorScheme,
    double? fontScale,
    AccessMethod? accessMethod,
    bool? isActive,
    ProfileSettings? settings,
    bool clearAvatarPath = false,
    bool clearVoiceId = false,
  }) =>
      Profile(
        id: id,
        uuid: uuid,
        name: name ?? this.name,
        type: type ?? this.type,
        language: language ?? this.language,
        voiceId: clearVoiceId ? null : (voiceId ?? this.voiceId),
        avatarPath: clearAvatarPath ? null : (avatarPath ?? this.avatarPath),
        colorScheme: colorScheme ?? this.colorScheme,
        fontScale: fontScale ?? this.fontScale,
        accessMethod: accessMethod ?? this.accessMethod,
        isActive: isActive ?? this.isActive,
        settings: settings ?? this.settings,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
      );

  String get displayLanguage {
    const names = {
      'en': 'English',
      'en-AU': 'English (Australia)',
      'en-US': 'English (US)',
      'en-GB': 'English (UK)',
      'es': 'Spanish',
      'es-ES': 'Spanish',
      'fr': 'French',
      'fr-FR': 'French',
      'de': 'German',
      'de-DE': 'German',
      'it': 'Italian',
      'it-IT': 'Italian',
      'pt': 'Portuguese',
      'pt-BR': 'Portuguese (Brazil)',
      'ar': 'Arabic',
      'ar-SA': 'Arabic',
      'zh': 'Chinese',
      'zh-CN': 'Chinese (Simplified)',
      'ja': 'Japanese',
      'ja-JP': 'Japanese',
      'ko': 'Korean',
      'ko-KR': 'Korean',
      'nl-NL': 'Dutch',
      'pl-PL': 'Polish',
      'sv-SE': 'Swedish',
    };
    return names[language] ?? language.toUpperCase();
  }

  @override
  List<Object?> get props => [id, uuid, name, type, language, isActive, settings];
}
