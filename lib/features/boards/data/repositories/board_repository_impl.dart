import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/board.dart';
import '../../domain/entities/symbol.dart';

class BoardRepository {
  final AppDatabase _db;
  final _uuid = const Uuid();

  BoardRepository(this._db);

  Future<List<Board>> getBoardsForProfile(int profileId) async {
    final rows = await _db.boards.getByProfile(profileId);
    return rows.map(Board.fromRow).toList();
  }

  Future<Board?> getHomeBoard(int profileId) async {
    final row = await _db.boards.getHome(profileId);
    return row != null ? Board.fromRow(row) : null;
  }

  Future<Board?> getBoardById(int id) async {
    final row = await _db.boards.getById(id);
    return row != null ? Board.fromRow(row) : null;
  }

  Future<List<Board>> getChildBoards(int parentBoardId) async {
    final rows = await _db.boards.getChildren(parentBoardId);
    return rows.map(Board.fromRow).toList();
  }

  Future<Board> createBoard({
    required int profileId,
    required String name,
    int columns = 4,
    int rows = 4,
    Color backgroundColor = const Color(0xFFF5F5F5),
    BoardType type = BoardType.static_,
    int? parentBoardId,
  }) async {
    final now = DateTime.now();
    final row = BoardRow(
      id: 0,
      uuid: _uuid.v4(),
      profileId: profileId,
      name: name,
      description: '',
      columns: columns,
      rows: rows,
      type: switch (type) {
        BoardType.folder => 'folder',
        BoardType.dynamic_ => 'dynamic',
        BoardType.static_ => 'static',
      },
      parentBoardId: parentBoardId,
      backgroundColor:
          '#${backgroundColor.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}',
      isHome: false,
      isSystem: false,
      sortOrder: 0,
      createdAt: now,
      updatedAt: now,
    );

    final id = await _db.boards.insert(row);
    final created = await _db.boards.getById(id);
    return Board.fromRow(created!);
  }

  Future<void> updateBoard(Board board) async {
    await _db.boards.update(board.toRow());
  }

  Future<void> deleteBoard(int boardId) async {
    await _db.boards.delete(boardId);
  }

  Future<void> setHomeBoard(int boardId, int profileId) async {
    await _db.boards.setHome(boardId, profileId);
  }

  // ── Symbols ────────────────────────────────────────────────────────────────

  Future<List<Symbol>> getSymbolsForBoard(int boardId) async {
    final rows = await _db.symbols.getByBoard(boardId);
    return rows.map(Symbol.fromRow).toList();
  }

  Future<Symbol> createSymbol({
    required int boardId,
    required String label,
    required int gridRow,
    required int gridCol,
    Color backgroundColor = const Color(0xFF1565C0),
    Color textColor = const Color(0xFFFFFFFF),
    SymbolAction action = SymbolAction.speak,
    int? targetBoardId,
    String? imagePath,
    String? imageUrl,
    String? voiceText,
  }) async {
    final now = DateTime.now();
    final row = SymbolRow(
      id: 0,
      uuid: _uuid.v4(),
      boardId: boardId,
      label: label,
      imagePath: imagePath,
      imageUrl: imageUrl,
      voiceText: voiceText,
      backgroundColor:
          '#${backgroundColor.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}',
      textColor:
          '#${textColor.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}',
      action: switch (action) {
        SymbolAction.navigate => 'navigate',
        SymbolAction.script => 'script',
        SymbolAction.externalLink => 'external_link',
        SymbolAction.speak => 'speak',
      },
      targetBoardId: targetBoardId,
      gridRow: gridRow,
      gridCol: gridCol,
      rowSpan: 1,
      colSpan: 1,
      isVisible: true,
      usageCount: 0,
      sortOrder: gridRow * 100 + gridCol,
      createdAt: now,
      updatedAt: now,
    );

    final id = await _db.symbols.insert(row);
    final created = await _db.symbols.getById(id);
    return Symbol.fromRow(created!);
  }

  Future<void> updateSymbol(Symbol symbol) async {
    await _db.symbols.update(symbol.toRow());
  }

  Future<void> deleteSymbol(int symbolId) async {
    await _db.symbols.delete(symbolId);
  }

  Future<void> incrementSymbolUsage(int symbolId) async {
    await _db.symbols.incrementUsage(symbolId);
  }

  Future<List<Symbol>> searchSymbols(int profileId, String query) async {
    final rows = await _db.symbols.search(profileId, query);
    return rows.map(Symbol.fromRow).toList();
  }
}
