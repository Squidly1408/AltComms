import 'package:flutter_test/flutter_test.dart';
import 'package:altcomms/core/database/daos/goals_dao.dart';

void main() {
  const now = 1_000_000;

  group('GoalRow', () {
    test('fromMap roundtrips through toMap', () {
      final row = GoalRow(
        id: 1,
        profileId: 42,
        title: 'Test goal',
        description: 'A description',
        target: 20,
        current: 5,
        createdAt: now,
        updatedAt: now,
      );

      final map = row.toMap();
      final restored = GoalRow.fromMap(map);

      expect(restored.id, 1);
      expect(restored.profileId, 42);
      expect(restored.title, 'Test goal');
      expect(restored.description, 'A description');
      expect(restored.target, 20);
      expect(restored.current, 5);
      expect(restored.isDone, false);
      expect(restored.createdAt, now);
      expect(restored.updatedAt, now);
    });

    test('isDone defaults to false', () {
      final row = GoalRow(
        profileId: 1,
        title: 'x',
        createdAt: now,
        updatedAt: now,
      );
      expect(row.isDone, false);
    });

    test('isDone is preserved through toMap / fromMap as integer flag', () {
      final row = GoalRow(
        profileId: 1,
        title: 'done goal',
        isDone: true,
        createdAt: now,
        updatedAt: now,
      );

      final map = row.toMap();
      expect(map['is_done'], 1);

      final restored = GoalRow.fromMap(map);
      expect(restored.isDone, true);
    });

    test('toMap omits id when id is null', () {
      final row = GoalRow(
        profileId: 1,
        title: 'new',
        createdAt: now,
        updatedAt: now,
      );
      expect(row.toMap().containsKey('id'), false);
    });

    test('copyWith overrides specified fields', () {
      final row = GoalRow(
        profileId: 1,
        title: 'original',
        createdAt: now,
        updatedAt: now,
      );
      final updated = row.copyWith(title: 'updated', current: 5);

      expect(updated.title, 'updated');
      expect(updated.current, 5);
      expect(updated.profileId, 1); // unchanged
    });

    test('copyWith preserves all unchanged fields', () {
      final row = GoalRow(
        id: 7,
        profileId: 3,
        title: 'keep me',
        description: 'desc',
        target: 15,
        current: 4,
        dueDate: 9999,
        isDone: false,
        createdAt: now,
        updatedAt: now,
      );
      final copy = row.copyWith(current: 5);

      expect(copy.id, 7);
      expect(copy.profileId, 3);
      expect(copy.title, 'keep me');
      expect(copy.description, 'desc');
      expect(copy.target, 15);
      expect(copy.dueDate, 9999);
      expect(copy.isDone, false);
      expect(copy.createdAt, now);
    });

    test('target defaults to 10 and current defaults to 0', () {
      final row = GoalRow(
        profileId: 1,
        title: 'defaults',
        createdAt: now,
        updatedAt: now,
      );
      expect(row.target, 10);
      expect(row.current, 0);
    });

    test('fromMap uses default target 10 when key is absent', () {
      final map = <String, dynamic>{
        'profile_id': 1,
        'title': 'no target key',
        'created_at': now,
        'updated_at': now,
      };
      final row = GoalRow.fromMap(map);
      expect(row.target, 10);
      expect(row.current, 0);
    });
  });
}
