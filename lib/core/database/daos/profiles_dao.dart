import 'package:sqflite/sqflite.dart';

import '../../utils/logger.dart';

class ProfileRow {
  final int id;
  final String uuid;
  final String name;
  final String type;
  final String language;
  final String? voiceId;
  final String? avatarPath;
  final int colorScheme;
  final double fontScale;
  final String accessMethod;
  final bool isActive;
  final String settingsJson;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ProfileRow({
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
    required this.settingsJson,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ProfileRow.fromMap(Map<String, dynamic> m) => ProfileRow(
        id: m['id'] as int,
        uuid: m['uuid'] as String,
        name: m['name'] as String,
        type: m['type'] as String,
        language: m['language'] as String,
        voiceId: m['voice_id'] as String?,
        avatarPath: m['avatar_path'] as String?,
        colorScheme: m['color_scheme'] as int,
        fontScale: (m['font_scale'] as num).toDouble(),
        accessMethod: m['access_method'] as String,
        isActive: (m['is_active'] as int) == 1,
        settingsJson: m['settings_json'] as String,
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(m['updated_at'] as int),
      );

  Map<String, dynamic> toMap() => {
        'uuid': uuid,
        'name': name,
        'type': type,
        'language': language,
        'voice_id': voiceId,
        'avatar_path': avatarPath,
        'color_scheme': colorScheme,
        'font_scale': fontScale,
        'access_method': accessMethod,
        'is_active': isActive ? 1 : 0,
        'settings_json': settingsJson,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };

  ProfileRow copyWith({
    String? name,
    String? type,
    String? language,
    String? voiceId,
    String? avatarPath,
    int? colorScheme,
    double? fontScale,
    String? accessMethod,
    bool? isActive,
    String? settingsJson,
  }) =>
      ProfileRow(
        id: id,
        uuid: uuid,
        name: name ?? this.name,
        type: type ?? this.type,
        language: language ?? this.language,
        voiceId: voiceId ?? this.voiceId,
        avatarPath: avatarPath ?? this.avatarPath,
        colorScheme: colorScheme ?? this.colorScheme,
        fontScale: fontScale ?? this.fontScale,
        accessMethod: accessMethod ?? this.accessMethod,
        isActive: isActive ?? this.isActive,
        settingsJson: settingsJson ?? this.settingsJson,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
      );
}

class ProfilesDao {
  late Database db;

  ProfilesDao(this.db);

  Future<List<ProfileRow>> getAll() async {
    final rows = await db.query('profiles', orderBy: 'created_at ASC');
    return rows.map(ProfileRow.fromMap).toList();
  }

  Future<ProfileRow?> getById(int id) async {
    final rows = await db.query('profiles', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : ProfileRow.fromMap(rows.first);
  }

  Future<ProfileRow?> getActive() async {
    final rows = await db.query(
      'profiles',
      where: 'is_active = 1',
      limit: 1,
    );
    return rows.isEmpty ? null : ProfileRow.fromMap(rows.first);
  }

  Future<int> insert(ProfileRow row) async {
    final id = await db.insert('profiles', row.toMap());
    AppLogger.debug('Profile inserted: id=$id, name=${row.name}');
    return id;
  }

  Future<void> update(ProfileRow row) async {
    final map = row.toMap();
    map['updated_at'] = DateTime.now().millisecondsSinceEpoch;
    await db.update('profiles', map, where: 'id = ?', whereArgs: [row.id]);
  }

  Future<void> setActive(int profileId) async {
    await db.transaction((txn) async {
      await txn.update('profiles', {'is_active': 0});
      await txn.update(
        'profiles',
        {
          'is_active': 1,
          'updated_at': DateTime.now().millisecondsSinceEpoch,
        },
        where: 'id = ?',
        whereArgs: [profileId],
      );
    });
  }

  Future<void> delete(int id) async {
    await db.delete('profiles', where: 'id = ?', whereArgs: [id]);
    AppLogger.debug('Profile deleted: id=$id');
  }

  Future<int> count() async {
    final result = await db.rawQuery('SELECT COUNT(*) as c FROM profiles');
    return (result.first['c'] as int?) ?? 0;
  }
}
