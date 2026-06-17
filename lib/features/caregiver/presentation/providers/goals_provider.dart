import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';

class GoalsNotifier extends AsyncNotifier<List<GoalRow>> {
  int? _profileId;

  @override
  Future<List<GoalRow>> build() async => [];

  Future<void> load(int profileId) async {
    _profileId = profileId;
    state = const AsyncValue.loading();
    try {
      final rows = await AppDatabase.instance.goals.getByProfile(profileId);
      state = AsyncValue.data(rows);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> add({
    required String title,
    String description = '',
    int target = 10,
    int? dueDateMs,
  }) async {
    if (_profileId == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    await AppDatabase.instance.goals.insert(GoalRow(
      profileId: _profileId!,
      title: title,
      description: description,
      target: target,
      dueDate: dueDateMs,
      createdAt: now,
      updatedAt: now,
    ));
    await load(_profileId!);
  }

  Future<void> increment(int id) async {
    await AppDatabase.instance.goals.increment(id);
    if (_profileId != null) await load(_profileId!);
  }

  Future<void> decrement(int id) async {
    await AppDatabase.instance.goals.decrement(id);
    if (_profileId != null) await load(_profileId!);
  }

  Future<void> delete(int id) async {
    await AppDatabase.instance.goals.delete(id);
    if (_profileId != null) await load(_profileId!);
  }
}

final goalsProvider = AsyncNotifierProvider<GoalsNotifier, List<GoalRow>>(
  GoalsNotifier.new,
);
