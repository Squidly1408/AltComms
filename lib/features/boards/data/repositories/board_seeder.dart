import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';

/// Seeds a new profile with a default vocabulary structure.
class BoardSeeder {
  final AppDatabase _db;
  final Uuid _uuid;

  BoardSeeder(this._db, this._uuid);

  Future<void> seedDefaultBoards({
    required int profileId,
    required String language,
  }) async {
    final now = DateTime.now();

    // ── Home board ─────────────────────────────────────────────────────────
    final homeId = await _db.boards.insert(BoardRow(
      id: 0,
      uuid: _uuid.v4(),
      profileId: profileId,
      name: 'Home',
      description: 'Main communication board',
      columns: 4,
      rows: 4,
      type: 'static',
      backgroundColor: '#F5F5F5',
      isHome: true,
      isSystem: true,
      sortOrder: 0,
      createdAt: now,
      updatedAt: now,
    ));

    // ── Category folder boards ─────────────────────────────────────────────
    final foodId = await _createFolder(profileId, 'Food & Drink', 0xFF4CAF50, now);
    final feelingsId = await _createFolder(profileId, 'Feelings', 0xFFF9A825, now);
    final activitiesId = await _createFolder(profileId, 'Activities', 0xFF1565C0, now);
    final peopleId = await _createFolder(profileId, 'People', 0xFF6A1B9A, now);
    final placesId = await _createFolder(profileId, 'Places', 0xFFE65100, now);
    final socialId = await _createFolder(profileId, 'Social', 0xFF00695C, now);

    // ── Home board symbols ─────────────────────────────────────────────────
    final homeSymbols = [
      // Row 0
      _makeSpeakSymbol(homeId, 'Yes', '✅', 0xFF2E7D32, 0xFFFFFFFF, 0, 0, now),
      _makeSpeakSymbol(homeId, 'No', '❌', 0xFFC62828, 0xFFFFFFFF, 0, 1, now),
      _makeSpeakSymbol(homeId, 'Help', '🆘', 0xFFE65100, 0xFFFFFFFF, 0, 2, now),
      _makeSpeakSymbol(homeId, 'Stop', '✋', 0xFF880E4F, 0xFFFFFFFF, 0, 3, now),
      // Row 1
      _makeSpeakSymbol(homeId, 'I want', '🫴', 0xFF1565C0, 0xFFFFFFFF, 1, 0, now),
      _makeSpeakSymbol(homeId, 'I need', '💭', 0xFF01579B, 0xFFFFFFFF, 1, 1, now),
      _makeSpeakSymbol(homeId, 'I like', '❤️', 0xFFAD1457, 0xFFFFFFFF, 1, 2, now),
      _makeSpeakSymbol(homeId, 'More', '➕', 0xFF1B5E20, 0xFFFFFFFF, 1, 3, now),
      // Row 2 — Folder navigation
      _makeFolderSymbol(homeId, 'Food & Drink', '🍎', 0xFF4CAF50, 0xFFFFFFFF, foodId, 2, 0, now),
      _makeFolderSymbol(homeId, 'Feelings', '😊', 0xFFF9A825, 0xFF212121, feelingsId, 2, 1, now),
      _makeFolderSymbol(homeId, 'Activities', '🎮', 0xFF1565C0, 0xFFFFFFFF, activitiesId, 2, 2, now),
      _makeFolderSymbol(homeId, 'People', '👤', 0xFF6A1B9A, 0xFFFFFFFF, peopleId, 2, 3, now),
      // Row 3
      _makeFolderSymbol(homeId, 'Places', '📍', 0xFFE65100, 0xFFFFFFFF, placesId, 3, 0, now),
      _makeFolderSymbol(homeId, 'Social', '👋', 0xFF00695C, 0xFFFFFFFF, socialId, 3, 1, now),
      _makeSpeakSymbol(homeId, 'Good', '👍', 0xFF2E7D32, 0xFFFFFFFF, 3, 2, now),
      _makeSpeakSymbol(homeId, 'All done', '🏁', 0xFF37474F, 0xFFFFFFFF, 3, 3, now),
    ];

    await _db.symbols.batchInsert(homeSymbols);

    // ── Food board ─────────────────────────────────────────────────────────
    final foodSymbols = _foodSymbols(foodId, now);
    await _db.symbols.batchInsert(foodSymbols);

    // ── Feelings board ─────────────────────────────────────────────────────
    final feelingSymbols = _feelingSymbols(feelingsId, now);
    await _db.symbols.batchInsert(feelingSymbols);

    // ── Social board ───────────────────────────────────────────────────────
    final socialSymbols = _socialSymbols(socialId, now);
    await _db.symbols.batchInsert(socialSymbols);
  }

  Future<int> _createFolder(
    int profileId,
    String name,
    int colorValue,
    DateTime now,
  ) =>
      _db.boards.insert(BoardRow(
        id: 0,
        uuid: _uuid.v4(),
        profileId: profileId,
        name: name,
        description: '',
        columns: 4,
        rows: 4,
        type: 'folder',
        backgroundColor: '#F5F5F5',
        isHome: false,
        isSystem: true,
        sortOrder: 0,
        createdAt: now,
        updatedAt: now,
      ));

  SymbolRow _makeSpeakSymbol(
    int boardId,
    String label,
    String emoji,
    int bgColor,
    int textColor,
    int row,
    int col,
    DateTime now,
  ) =>
      SymbolRow(
        id: 0,
        uuid: _uuid.v4(),
        boardId: boardId,
        label: label,
        voiceText: label,
        backgroundColor: _hexFromInt(bgColor),
        textColor: _hexFromInt(textColor),
        action: 'speak',
        gridRow: row,
        gridCol: col,
        rowSpan: 1,
        colSpan: 1,
        isVisible: true,
        usageCount: 0,
        sortOrder: row * 4 + col,
        createdAt: now,
        updatedAt: now,
      );

  SymbolRow _makeFolderSymbol(
    int boardId,
    String label,
    String emoji,
    int bgColor,
    int textColor,
    int targetBoardId,
    int row,
    int col,
    DateTime now,
  ) =>
      SymbolRow(
        id: 0,
        uuid: _uuid.v4(),
        boardId: boardId,
        label: label,
        backgroundColor: _hexFromInt(bgColor),
        textColor: _hexFromInt(textColor),
        action: 'navigate',
        targetBoardId: targetBoardId,
        gridRow: row,
        gridCol: col,
        rowSpan: 1,
        colSpan: 1,
        isVisible: true,
        usageCount: 0,
        sortOrder: row * 4 + col,
        createdAt: now,
        updatedAt: now,
      );

  List<SymbolRow> _foodSymbols(int boardId, DateTime now) => [
        _makeSpeakSymbol(boardId, 'Water', '💧', 0xFF0288D1, 0xFFFFFFFF, 0, 0, now),
        _makeSpeakSymbol(boardId, 'Milk', '🥛', 0xFFECEFF1, 0xFF212121, 0, 1, now),
        _makeSpeakSymbol(boardId, 'Juice', '🧃', 0xFFF57F17, 0xFFFFFFFF, 0, 2, now),
        _makeSpeakSymbol(boardId, 'Snack', '🍪', 0xFF795548, 0xFFFFFFFF, 0, 3, now),
        _makeSpeakSymbol(boardId, 'Apple', '🍎', 0xFFC62828, 0xFFFFFFFF, 1, 0, now),
        _makeSpeakSymbol(boardId, 'Banana', '🍌', 0xFFF9A825, 0xFF212121, 1, 1, now),
        _makeSpeakSymbol(boardId, 'Bread', '🍞', 0xFF8D6E63, 0xFFFFFFFF, 1, 2, now),
        _makeSpeakSymbol(boardId, 'Cheese', '🧀', 0xFFF57F17, 0xFFFFFFFF, 1, 3, now),
        _makeSpeakSymbol(boardId, 'Chicken', '🍗', 0xFFFF8F00, 0xFFFFFFFF, 2, 0, now),
        _makeSpeakSymbol(boardId, 'Rice', '🍚', 0xFFECEFF1, 0xFF212121, 2, 1, now),
        _makeSpeakSymbol(boardId, 'Pizza', '🍕', 0xFFE65100, 0xFFFFFFFF, 2, 2, now),
        _makeSpeakSymbol(boardId, 'Soup', '🍜', 0xFFFF8F00, 0xFFFFFFFF, 2, 3, now),
      ];

  List<SymbolRow> _feelingSymbols(int boardId, DateTime now) => [
        _makeSpeakSymbol(boardId, 'Happy', '😊', 0xFFF9A825, 0xFF212121, 0, 0, now),
        _makeSpeakSymbol(boardId, 'Sad', '😢', 0xFF1565C0, 0xFFFFFFFF, 0, 1, now),
        _makeSpeakSymbol(boardId, 'Angry', '😠', 0xFFC62828, 0xFFFFFFFF, 0, 2, now),
        _makeSpeakSymbol(boardId, 'Scared', '😨', 0xFF6A1B9A, 0xFFFFFFFF, 0, 3, now),
        _makeSpeakSymbol(boardId, 'Tired', '😴', 0xFF546E7A, 0xFFFFFFFF, 1, 0, now),
        _makeSpeakSymbol(boardId, 'Hungry', '🍽️', 0xFFE65100, 0xFFFFFFFF, 1, 1, now),
        _makeSpeakSymbol(boardId, 'Hurt', '🤕', 0xFFAD1457, 0xFFFFFFFF, 1, 2, now),
        _makeSpeakSymbol(boardId, 'Bored', '😑', 0xFF78909C, 0xFFFFFFFF, 1, 3, now),
        _makeSpeakSymbol(boardId, 'Excited', '🤩', 0xFFFF6F00, 0xFFFFFFFF, 2, 0, now),
        _makeSpeakSymbol(boardId, 'Confused', '😕', 0xFF558B2F, 0xFFFFFFFF, 2, 1, now),
        _makeSpeakSymbol(boardId, 'Calm', '😌', 0xFF00695C, 0xFFFFFFFF, 2, 2, now),
        _makeSpeakSymbol(boardId, 'Loved', '🥰', 0xFFAD1457, 0xFFFFFFFF, 2, 3, now),
      ];

  List<SymbolRow> _socialSymbols(int boardId, DateTime now) => [
        _makeSpeakSymbol(boardId, 'Hello', '👋', 0xFF00695C, 0xFFFFFFFF, 0, 0, now),
        _makeSpeakSymbol(boardId, 'Goodbye', '🚶', 0xFF37474F, 0xFFFFFFFF, 0, 1, now),
        _makeSpeakSymbol(boardId, 'Please', '🙏', 0xFF4527A0, 0xFFFFFFFF, 0, 2, now),
        _makeSpeakSymbol(boardId, 'Thank you', '😊', 0xFF2E7D32, 0xFFFFFFFF, 0, 3, now),
        _makeSpeakSymbol(boardId, 'Sorry', '😔', 0xFF880E4F, 0xFFFFFFFF, 1, 0, now),
        _makeSpeakSymbol(boardId, "I'm okay", '👌', 0xFF1565C0, 0xFFFFFFFF, 1, 1, now),
        _makeSpeakSymbol(boardId, 'Wait', '⏳', 0xFFF57F17, 0xFF212121, 1, 2, now),
        _makeSpeakSymbol(boardId, 'Look', '👀', 0xFF006064, 0xFFFFFFFF, 1, 3, now),
      ];

  static String _hexFromInt(int value) {
    final hex = value.toRadixString(16).padLeft(8, '0');
    return '#${hex.substring(2).toUpperCase()}';
  }
}
