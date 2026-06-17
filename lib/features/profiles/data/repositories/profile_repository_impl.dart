import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/storage/preferences_storage.dart';
import '../../../../core/utils/logger.dart';
import '../../../boards/data/repositories/board_seeder.dart';
import '../../domain/entities/profile.dart';

class ProfileRepository {
  final AppDatabase _db;
  final PreferencesStorage _prefs;
  final _uuid = const Uuid();

  ProfileRepository(this._db, this._prefs);

  Future<List<Profile>> getAll() async {
    final rows = await _db.profiles.getAll();
    return rows.map(Profile.fromRow).toList();
  }

  Future<Profile?> getActive() async {
    final id = _prefs.activeProfileId;
    if (id == null) return null;
    final row = await _db.profiles.getById(id);
    return row != null ? Profile.fromRow(row) : null;
  }

  Future<Profile> create({
    required String name,
    required ProfileType type,
    String language = 'en-AU',
  }) async {
    final now = DateTime.now();
    final row = ProfileRow(
      id: 0,
      uuid: _uuid.v4(),
      name: name,
      type: type.name,
      language: language,
      colorScheme: 0,
      fontScale: 1.0,
      accessMethod: AccessMethod.touch.name,
      isActive: false,
      settingsJson: '{}',
      createdAt: now,
      updatedAt: now,
    );

    final id = await _db.profiles.insert(row);
    final created = await _db.profiles.getById(id);

    // Seed default home board for the new profile
    await BoardSeeder(_db, _uuid).seedDefaultBoards(
      profileId: id,
      language: language,
    );

    AppLogger.info('Profile created: $name (id=$id)');
    return Profile.fromRow(created!);
  }

  Future<void> update(Profile profile) async {
    await _db.profiles.update(profile.toRow());
  }

  Future<void> setActive(int profileId) async {
    await _db.profiles.setActive(profileId);
    await _prefs.setActiveProfileId(profileId);
    AppLogger.info('Active profile set to $profileId');
  }

  Future<void> delete(int profileId) async {
    final activeId = _prefs.activeProfileId;
    await _db.profiles.delete(profileId);

    if (activeId == profileId) {
      await _prefs.clearActiveProfileId();
      final remaining = await _db.profiles.getAll();
      if (remaining.isNotEmpty) {
        await setActive(remaining.first.id);
      }
    }
  }

  Future<bool> hasAnyProfile() async {
    final count = await _db.profiles.count();
    return count > 0;
  }
}
