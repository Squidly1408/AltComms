import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/storage/preferences_storage.dart';
import '../../../profiles/data/repositories/profile_repository_impl.dart';
import '../../../profiles/domain/entities/profile.dart';

// ── Singletons ─────────────────────────────────────────────────────────────

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(AppDatabase.instance, PreferencesStorage.instance);
});

// ── Profile list ───────────────────────────────────────────────────────────

class ProfileListNotifier extends StateNotifier<AsyncValue<List<Profile>>> {
  final ProfileRepository _repo;

  ProfileListNotifier(this._repo) : super(const AsyncValue.loading()) {
    load();
  }

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      final profiles = await _repo.getAll();
      state = AsyncValue.data(profiles);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> createProfile({
    required String name,
    required ProfileType type,
    String language = 'en-AU',
  }) async {
    await _repo.create(name: name, type: type, language: language);
    await load();
  }

  Future<void> updateProfile(Profile profile) async {
    await _repo.update(profile);
    await load();
  }

  Future<void> deleteProfile(int id) async {
    await _repo.delete(id);
    await load();
  }
}

final profileListProvider =
    StateNotifierProvider<ProfileListNotifier, AsyncValue<List<Profile>>>((ref) {
  return ProfileListNotifier(ref.watch(profileRepositoryProvider));
});

// ── Active profile ─────────────────────────────────────────────────────────

class ActiveProfileNotifier extends StateNotifier<AsyncValue<Profile?>> {
  final ProfileRepository _repo;

  ActiveProfileNotifier(this._repo) : super(const AsyncValue.loading()) {
    load();
  }

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      final profile = await _repo.getActive();
      state = AsyncValue.data(profile);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> switchTo(int profileId) async {
    await _repo.setActive(profileId);
    await load();
  }

  Future<void> refresh() => load();

  Future<void> updateActive(Profile profile) async {
    await _repo.update(profile);
    await load();
  }
}

final activeProfileProvider =
    StateNotifierProvider<ActiveProfileNotifier, AsyncValue<Profile?>>((ref) {
  return ActiveProfileNotifier(ref.watch(profileRepositoryProvider));
});
