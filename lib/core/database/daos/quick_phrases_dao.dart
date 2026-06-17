import 'package:sqflite/sqflite.dart';

class QuickPhraseRow {
  final int? id;
  final String uuid;
  final int profileId;
  final String text;
  final String category;
  final bool isEmergency;
  final int sortOrder;
  final int usageCount;
  final String? backgroundColor;
  final int createdAt;

  const QuickPhraseRow({
    this.id,
    required this.uuid,
    required this.profileId,
    required this.text,
    this.category = 'general',
    this.isEmergency = false,
    this.sortOrder = 0,
    this.usageCount = 0,
    this.backgroundColor,
    required this.createdAt,
  });

  factory QuickPhraseRow.fromMap(Map<String, dynamic> m) => QuickPhraseRow(
        id: m['id'] as int?,
        uuid: m['uuid'] as String,
        profileId: m['profile_id'] as int,
        text: m['text'] as String,
        category: m['category'] as String? ?? 'general',
        isEmergency: (m['is_emergency'] as int) == 1,
        sortOrder: m['sort_order'] as int,
        usageCount: m['usage_count'] as int? ?? 0,
        backgroundColor: m['background_color'] as String?,
        createdAt: m['created_at'] as int,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'uuid': uuid,
        'profile_id': profileId,
        'text': text,
        'category': category,
        'is_emergency': isEmergency ? 1 : 0,
        'sort_order': sortOrder,
        'usage_count': usageCount,
        'background_color': backgroundColor,
        'created_at': createdAt,
      };

  QuickPhraseRow copyWith({
    int? id,
    String? uuid,
    int? profileId,
    String? text,
    String? category,
    bool? isEmergency,
    int? sortOrder,
    int? usageCount,
    String? backgroundColor,
    int? createdAt,
  }) =>
      QuickPhraseRow(
        id: id ?? this.id,
        uuid: uuid ?? this.uuid,
        profileId: profileId ?? this.profileId,
        text: text ?? this.text,
        category: category ?? this.category,
        isEmergency: isEmergency ?? this.isEmergency,
        sortOrder: sortOrder ?? this.sortOrder,
        usageCount: usageCount ?? this.usageCount,
        backgroundColor: backgroundColor ?? this.backgroundColor,
        createdAt: createdAt ?? this.createdAt,
      );
}

class QuickPhrasesDao {
  Database _db;
  QuickPhrasesDao(this._db);

  // ignore: avoid_setters_without_getters
  set db(Database db) => _db = db;

  Future<List<QuickPhraseRow>> getByProfile(int profileId) async {
    final rows = await _db.query(
      'quick_phrases',
      where: 'profile_id = ?',
      whereArgs: [profileId],
      orderBy: 'sort_order ASC, created_at ASC',
    );
    return rows.map(QuickPhraseRow.fromMap).toList();
  }

  Future<List<QuickPhraseRow>> getEmergency(int profileId) async {
    final rows = await _db.query(
      'quick_phrases',
      where: 'profile_id = ? AND is_emergency = 1',
      whereArgs: [profileId],
      orderBy: 'sort_order ASC',
    );
    return rows.map(QuickPhraseRow.fromMap).toList();
  }

  Future<int> insert(QuickPhraseRow row) =>
      _db.insert('quick_phrases', row.toMap());

  Future<int> update(QuickPhraseRow row) => _db.update(
        'quick_phrases',
        row.toMap(),
        where: 'id = ?',
        whereArgs: [row.id],
      );

  Future<void> reorder(List<int> ids) async {
    final batch = _db.batch();
    for (int i = 0; i < ids.length; i++) {
      batch.update(
        'quick_phrases',
        {'sort_order': i},
        where: 'id = ?',
        whereArgs: [ids[i]],
      );
    }
    await batch.commit(noResult: true);
  }

  Future<int> delete(int id) =>
      _db.delete('quick_phrases', where: 'id = ?', whereArgs: [id]);
}
