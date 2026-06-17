import 'package:sqflite/sqflite.dart';

class SymbolRow {
  final int id;
  final String uuid;
  final int boardId;
  final String label;
  final String? imagePath;
  final String? imageUrl;
  final String? voiceText;
  final String? voiceId;
  final String backgroundColor;
  final String textColor;
  final String? borderColor;
  final String action;
  final int? targetBoardId;
  final String? scriptAction;
  final int gridRow;
  final int gridCol;
  final int rowSpan;
  final int colSpan;
  final bool isVisible;
  final int usageCount;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  const SymbolRow({
    required this.id,
    required this.uuid,
    required this.boardId,
    required this.label,
    this.imagePath,
    this.imageUrl,
    this.voiceText,
    this.voiceId,
    required this.backgroundColor,
    required this.textColor,
    this.borderColor,
    required this.action,
    this.targetBoardId,
    this.scriptAction,
    required this.gridRow,
    required this.gridCol,
    required this.rowSpan,
    required this.colSpan,
    required this.isVisible,
    required this.usageCount,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
  });

  factory SymbolRow.fromMap(Map<String, dynamic> m) => SymbolRow(
        id: m['id'] as int,
        uuid: m['uuid'] as String,
        boardId: m['board_id'] as int,
        label: m['label'] as String,
        imagePath: m['image_path'] as String?,
        imageUrl: m['image_url'] as String?,
        voiceText: m['voice_text'] as String?,
        voiceId: m['voice_id'] as String?,
        backgroundColor: m['background_color'] as String,
        textColor: m['text_color'] as String,
        borderColor: m['border_color'] as String?,
        action: m['action'] as String,
        targetBoardId: m['target_board_id'] as int?,
        scriptAction: m['script_action'] as String?,
        gridRow: m['grid_row'] as int,
        gridCol: m['grid_col'] as int,
        rowSpan: m['row_span'] as int,
        colSpan: m['col_span'] as int,
        isVisible: (m['is_visible'] as int) == 1,
        usageCount: m['usage_count'] as int,
        sortOrder: m['sort_order'] as int,
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(m['updated_at'] as int),
      );

  Map<String, dynamic> toMap() => {
        'uuid': uuid,
        'board_id': boardId,
        'label': label,
        'image_path': imagePath,
        'image_url': imageUrl,
        'voice_text': voiceText,
        'voice_id': voiceId,
        'background_color': backgroundColor,
        'text_color': textColor,
        'border_color': borderColor,
        'action': action,
        'target_board_id': targetBoardId,
        'script_action': scriptAction,
        'grid_row': gridRow,
        'grid_col': gridCol,
        'row_span': rowSpan,
        'col_span': colSpan,
        'is_visible': isVisible ? 1 : 0,
        'usage_count': usageCount,
        'sort_order': sortOrder,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };

  SymbolRow copyWith({
    String? label,
    String? imagePath,
    String? imageUrl,
    String? voiceText,
    String? voiceId,
    String? backgroundColor,
    String? textColor,
    String? borderColor,
    String? action,
    int? targetBoardId,
    String? scriptAction,
    int? gridRow,
    int? gridCol,
    int? rowSpan,
    int? colSpan,
    bool? isVisible,
    int? usageCount,
    int? sortOrder,
  }) =>
      SymbolRow(
        id: id,
        uuid: uuid,
        boardId: boardId,
        label: label ?? this.label,
        imagePath: imagePath ?? this.imagePath,
        imageUrl: imageUrl ?? this.imageUrl,
        voiceText: voiceText ?? this.voiceText,
        voiceId: voiceId ?? this.voiceId,
        backgroundColor: backgroundColor ?? this.backgroundColor,
        textColor: textColor ?? this.textColor,
        borderColor: borderColor ?? this.borderColor,
        action: action ?? this.action,
        targetBoardId: targetBoardId ?? this.targetBoardId,
        scriptAction: scriptAction ?? this.scriptAction,
        gridRow: gridRow ?? this.gridRow,
        gridCol: gridCol ?? this.gridCol,
        rowSpan: rowSpan ?? this.rowSpan,
        colSpan: colSpan ?? this.colSpan,
        isVisible: isVisible ?? this.isVisible,
        usageCount: usageCount ?? this.usageCount,
        sortOrder: sortOrder ?? this.sortOrder,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
      );
}

class SymbolsDao {
  late Database db;

  SymbolsDao(this.db);

  Future<List<SymbolRow>> getByBoard(int boardId) async {
    final rows = await db.query(
      'symbols',
      where: 'board_id = ? AND is_visible = 1',
      whereArgs: [boardId],
      orderBy: 'grid_row ASC, grid_col ASC',
    );
    return rows.map(SymbolRow.fromMap).toList();
  }

  Future<SymbolRow?> getById(int id) async {
    final rows = await db.query('symbols', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : SymbolRow.fromMap(rows.first);
  }

  Future<List<SymbolRow>> search(int profileId, String query) async {
    final rows = await db.rawQuery(
      '''
      SELECT s.* FROM symbols s
      INNER JOIN boards b ON s.board_id = b.id
      WHERE b.profile_id = ? AND s.label LIKE ?
      ORDER BY s.usage_count DESC
      LIMIT 50
      ''',
      [profileId, '%$query%'],
    );
    return rows.map(SymbolRow.fromMap).toList();
  }

  Future<List<SymbolRow>> getMostUsed(int profileId, {int limit = 20}) async {
    final rows = await db.rawQuery(
      '''
      SELECT s.* FROM symbols s
      INNER JOIN boards b ON s.board_id = b.id
      WHERE b.profile_id = ? AND s.usage_count > 0
      ORDER BY s.usage_count DESC
      LIMIT ?
      ''',
      [profileId, limit],
    );
    return rows.map(SymbolRow.fromMap).toList();
  }

  Future<int> insert(SymbolRow row) async {
    return db.insert('symbols', row.toMap());
  }

  Future<void> update(SymbolRow row) async {
    final map = row.toMap();
    map['updated_at'] = DateTime.now().millisecondsSinceEpoch;
    await db.update('symbols', map, where: 'id = ?', whereArgs: [row.id]);
  }

  Future<void> incrementUsage(int id) async {
    await db.rawUpdate(
      'UPDATE symbols SET usage_count = usage_count + 1, updated_at = ? WHERE id = ?',
      [DateTime.now().millisecondsSinceEpoch, id],
    );
  }

  Future<void> delete(int id) async {
    await db.delete('symbols', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteByBoard(int boardId) async {
    await db.delete('symbols', where: 'board_id = ?', whereArgs: [boardId]);
  }

  Future<void> batchInsert(List<SymbolRow> rows) async {
    final batch = db.batch();
    for (final row in rows) {
      batch.insert('symbols', row.toMap());
    }
    await batch.commit(noResult: true);
  }
}
