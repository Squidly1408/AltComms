import 'package:sqflite/sqflite.dart';

class GoalRow {
  final int? id;
  final int profileId;
  final String title;
  final String description;
  final int target;
  final int current;
  final int? dueDate; // unix ms, nullable
  final bool isDone;
  final int createdAt;
  final int updatedAt;

  const GoalRow({
    this.id,
    required this.profileId,
    required this.title,
    this.description = '',
    this.target = 10,
    this.current = 0,
    this.dueDate,
    this.isDone = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory GoalRow.fromMap(Map<String, dynamic> m) => GoalRow(
    id: m['id'] as int?,
    profileId: m['profile_id'] as int,
    title: m['title'] as String,
    description: m['description'] as String? ?? '',
    target: m['target'] as int? ?? 10,
    current: m['current'] as int? ?? 0,
    dueDate: m['due_date'] as int?,
    isDone: (m['is_done'] as int? ?? 0) == 1,
    createdAt: m['created_at'] as int,
    updatedAt: m['updated_at'] as int,
  );

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'profile_id': profileId,
    'title': title,
    'description': description,
    'target': target,
    'current': current,
    'due_date': dueDate,
    'is_done': isDone ? 1 : 0,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  GoalRow copyWith({
    int? id,
    int? profileId,
    String? title,
    String? description,
    int? target,
    int? current,
    int? dueDate,
    bool? isDone,
    int? createdAt,
    int? updatedAt,
  }) => GoalRow(
    id: id ?? this.id,
    profileId: profileId ?? this.profileId,
    title: title ?? this.title,
    description: description ?? this.description,
    target: target ?? this.target,
    current: current ?? this.current,
    dueDate: dueDate ?? this.dueDate,
    isDone: isDone ?? this.isDone,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

class GoalsDao {
  Database _db;
  GoalsDao(this._db);

  // ignore: avoid_setters_without_getters
  set db(Database db) => _db = db;

  Future<List<GoalRow>> getByProfile(int profileId) async {
    final rows = await _db.query(
      'goals',
      where: 'profile_id = ?',
      whereArgs: [profileId],
      orderBy: 'is_done ASC, created_at ASC',
    );
    return rows.map(GoalRow.fromMap).toList();
  }

  Future<int> insert(GoalRow row) => _db.insert('goals', row.toMap());

  Future<int> update(GoalRow row) => _db.update(
    'goals',
    row.toMap(),
    where: 'id = ?',
    whereArgs: [row.id],
  );

  Future<int> delete(int id) =>
      _db.delete('goals', where: 'id = ?', whereArgs: [id]);

  Future<void> increment(int id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.rawUpdate('''
      UPDATE goals
      SET current = MIN(current + 1, target),
          is_done = CASE WHEN current + 1 >= target THEN 1 ELSE 0 END,
          updated_at = ?
      WHERE id = ?
    ''', [now, id]);
  }

  Future<void> decrement(int id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.rawUpdate('''
      UPDATE goals
      SET current = MAX(current - 1, 0),
          is_done = 0,
          updated_at = ?
      WHERE id = ?
    ''', [now, id]);
  }
}
