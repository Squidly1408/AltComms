import 'package:sqflite/sqflite.dart';

class BoardRow {
  final int id;
  final String uuid;
  final int profileId;
  final String name;
  final String description;
  final String? iconPath;
  final int columns;
  final int rows;
  final String type;
  final int? parentBoardId;
  final String backgroundColor;
  final bool isHome;
  final bool isSystem;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  const BoardRow({
    required this.id,
    required this.uuid,
    required this.profileId,
    required this.name,
    required this.description,
    this.iconPath,
    required this.columns,
    required this.rows,
    required this.type,
    this.parentBoardId,
    required this.backgroundColor,
    required this.isHome,
    required this.isSystem,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
  });

  factory BoardRow.fromMap(Map<String, dynamic> m) => BoardRow(
        id: m['id'] as int,
        uuid: m['uuid'] as String,
        profileId: m['profile_id'] as int,
        name: m['name'] as String,
        description: m['description'] as String? ?? '',
        iconPath: m['icon_path'] as String?,
        columns: m['columns'] as int,
        rows: m['rows'] as int,
        type: m['type'] as String,
        parentBoardId: m['parent_board_id'] as int?,
        backgroundColor: m['background_color'] as String,
        isHome: (m['is_home'] as int) == 1,
        isSystem: (m['is_system'] as int) == 1,
        sortOrder: m['sort_order'] as int,
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(m['updated_at'] as int),
      );

  Map<String, dynamic> toMap() => {
        'uuid': uuid,
        'profile_id': profileId,
        'name': name,
        'description': description,
        'icon_path': iconPath,
        'columns': columns,
        'rows': rows,
        'type': type,
        'parent_board_id': parentBoardId,
        'background_color': backgroundColor,
        'is_home': isHome ? 1 : 0,
        'is_system': isSystem ? 1 : 0,
        'sort_order': sortOrder,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };

  BoardRow copyWith({
    String? name,
    String? description,
    String? iconPath,
    int? columns,
    int? rows,
    String? type,
    int? parentBoardId,
    String? backgroundColor,
    bool? isHome,
    int? sortOrder,
  }) =>
      BoardRow(
        id: id,
        uuid: uuid,
        profileId: profileId,
        name: name ?? this.name,
        description: description ?? this.description,
        iconPath: iconPath ?? this.iconPath,
        columns: columns ?? this.columns,
        rows: rows ?? this.rows,
        type: type ?? this.type,
        parentBoardId: parentBoardId ?? this.parentBoardId,
        backgroundColor: backgroundColor ?? this.backgroundColor,
        isHome: isHome ?? this.isHome,
        isSystem: isSystem,
        sortOrder: sortOrder ?? this.sortOrder,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
      );
}

class BoardsDao {
  late Database db;

  BoardsDao(this.db);

  Future<List<BoardRow>> getByProfile(int profileId) async {
    final rows = await db.query(
      'boards',
      where: 'profile_id = ?',
      whereArgs: [profileId],
      orderBy: 'sort_order ASC, name ASC',
    );
    return rows.map(BoardRow.fromMap).toList();
  }

  Future<List<BoardRow>> getChildren(int parentBoardId) async {
    final rows = await db.query(
      'boards',
      where: 'parent_board_id = ?',
      whereArgs: [parentBoardId],
      orderBy: 'sort_order ASC',
    );
    return rows.map(BoardRow.fromMap).toList();
  }

  Future<BoardRow?> getById(int id) async {
    final rows = await db.query('boards', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : BoardRow.fromMap(rows.first);
  }

  Future<BoardRow?> getHome(int profileId) async {
    final rows = await db.query(
      'boards',
      where: 'profile_id = ? AND is_home = 1',
      whereArgs: [profileId],
      limit: 1,
    );
    return rows.isEmpty ? null : BoardRow.fromMap(rows.first);
  }

  Future<int> insert(BoardRow row) async {
    return db.insert('boards', row.toMap());
  }

  Future<void> update(BoardRow row) async {
    final map = row.toMap();
    map['updated_at'] = DateTime.now().millisecondsSinceEpoch;
    await db.update('boards', map, where: 'id = ?', whereArgs: [row.id]);
  }

  Future<void> setHome(int boardId, int profileId) async {
    await db.transaction((txn) async {
      await txn.update(
        'boards',
        {'is_home': 0},
        where: 'profile_id = ?',
        whereArgs: [profileId],
      );
      await txn.update(
        'boards',
        {'is_home': 1, 'updated_at': DateTime.now().millisecondsSinceEpoch},
        where: 'id = ?',
        whereArgs: [boardId],
      );
    });
  }

  Future<void> delete(int id) async {
    await db.delete('boards', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> reorder(List<({int id, int sortOrder})> updates) async {
    final batch = db.batch();
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final u in updates) {
      batch.update(
        'boards',
        {'sort_order': u.sortOrder, 'updated_at': now},
        where: 'id = ?',
        whereArgs: [u.id],
      );
    }
    await batch.commit(noResult: true);
  }
}
