import 'dart:convert';

/// Per-profile appearance and behaviour customisation.
///
/// Serialised to JSON and stored in [ProfileRow.settingsJson] so no DB
/// migration is needed to add new fields.
enum ButtonShape {
  sharp,     // 4 px radius  — crisp, clinical
  rounded,   // 12 px        — Material default
  bubbly,    // 20 px        — iOS-style soft
  soft,      // size×0.28    — very rounded
  circle,    // size÷2       — full circle
}

enum LabelPosition {
  bottom, // text below image (default)
  top,    // text above image
  hidden, // image-only mode
}

class ProfileSettings {
  final ButtonShape buttonShape;
  final LabelPosition labelPosition;
  final int? accentColorValue; // nullable ARGB int
  final double speechRate;
  final double speechPitch;
  final double speechVolume;
  final double gridGap;

  const ProfileSettings({
    this.buttonShape = ButtonShape.rounded,
    this.labelPosition = LabelPosition.bottom,
    this.accentColorValue,
    this.speechRate = 0.5,
    this.speechPitch = 1.0,
    this.speechVolume = 1.0,
    this.gridGap = 8.0,
  });

  static const ProfileSettings defaults = ProfileSettings();

  ProfileSettings copyWith({
    ButtonShape? buttonShape,
    LabelPosition? labelPosition,
    int? accentColorValue,
    double? speechRate,
    double? speechPitch,
    double? speechVolume,
    double? gridGap,
    bool clearAccentColor = false,
  }) =>
      ProfileSettings(
        buttonShape: buttonShape ?? this.buttonShape,
        labelPosition: labelPosition ?? this.labelPosition,
        accentColorValue: clearAccentColor
            ? null
            : (accentColorValue ?? this.accentColorValue),
        speechRate: speechRate ?? this.speechRate,
        speechPitch: speechPitch ?? this.speechPitch,
        speechVolume: speechVolume ?? this.speechVolume,
        gridGap: gridGap ?? this.gridGap,
      );

  factory ProfileSettings.fromJson(String json) {
    if (json.isEmpty || json == '{}') return const ProfileSettings();
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return ProfileSettings(
        buttonShape: ButtonShape.values.firstWhere(
          (e) => e.name == map['buttonShape'],
          orElse: () => ButtonShape.rounded,
        ),
        labelPosition: LabelPosition.values.firstWhere(
          (e) => e.name == map['labelPosition'],
          orElse: () => LabelPosition.bottom,
        ),
        accentColorValue: map['accentColorValue'] as int?,
        speechRate: (map['speechRate'] as num?)?.toDouble() ?? 0.5,
        speechPitch: (map['speechPitch'] as num?)?.toDouble() ?? 1.0,
        speechVolume: (map['speechVolume'] as num?)?.toDouble() ?? 1.0,
        gridGap: (map['gridGap'] as num?)?.toDouble() ?? 8.0,
      );
    } catch (_) {
      return const ProfileSettings();
    }
  }

  String toJson() => jsonEncode({
        'buttonShape': buttonShape.name,
        'labelPosition': labelPosition.name,
        if (accentColorValue != null) 'accentColorValue': accentColorValue,
        'speechRate': speechRate,
        'speechPitch': speechPitch,
        'speechVolume': speechVolume,
        'gridGap': gridGap,
      });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProfileSettings &&
          buttonShape == other.buttonShape &&
          labelPosition == other.labelPosition &&
          accentColorValue == other.accentColorValue &&
          speechRate == other.speechRate &&
          speechPitch == other.speechPitch &&
          speechVolume == other.speechVolume &&
          gridGap == other.gridGap;

  @override
  int get hashCode => Object.hash(
        buttonShape,
        labelPosition,
        accentColorValue,
        speechRate,
        speechPitch,
        speechVolume,
        gridGap,
      );
}
