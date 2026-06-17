import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import '../../../../core/database/daos/boards_dao.dart';

enum BoardType { static_, folder, dynamic_ }

class Board extends Equatable {
  final int id;
  final String uuid;
  final int profileId;
  final String name;
  final String description;
  final String? iconPath;
  final int columns;
  final int rows;
  final BoardType type;
  final int? parentBoardId;
  final Color backgroundColor;
  final bool isHome;
  final bool isSystem;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Board({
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

  factory Board.fromRow(BoardRow row) => Board(
        id: row.id,
        uuid: row.uuid,
        profileId: row.profileId,
        name: row.name,
        description: row.description,
        iconPath: row.iconPath,
        columns: row.columns,
        rows: row.rows,
        type: _typeFromString(row.type),
        parentBoardId: row.parentBoardId,
        backgroundColor: _colorFromHex(row.backgroundColor),
        isHome: row.isHome,
        isSystem: row.isSystem,
        sortOrder: row.sortOrder,
        createdAt: row.createdAt,
        updatedAt: row.updatedAt,
      );

  BoardRow toRow() => BoardRow(
        id: id,
        uuid: uuid,
        profileId: profileId,
        name: name,
        description: description,
        iconPath: iconPath,
        columns: columns,
        rows: rows,
        type: _typeToString(type),
        parentBoardId: parentBoardId,
        backgroundColor: _colorToHex(backgroundColor),
        isHome: isHome,
        isSystem: isSystem,
        sortOrder: sortOrder,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

  Board copyWith({
    String? name,
    String? description,
    String? iconPath,
    int? columns,
    int? rows,
    BoardType? type,
    int? parentBoardId,
    Color? backgroundColor,
    bool? isHome,
    int? sortOrder,
  }) =>
      Board(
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

  static BoardType _typeFromString(String s) => switch (s) {
        'folder' => BoardType.folder,
        'dynamic' => BoardType.dynamic_,
        _ => BoardType.static_,
      };

  static String _typeToString(BoardType t) => switch (t) {
        BoardType.folder => 'folder',
        BoardType.dynamic_ => 'dynamic',
        BoardType.static_ => 'static',
      };

  static Color _colorFromHex(String hex) {
    try {
      final clean = hex.replaceAll('#', '').replaceAll('0x', '');
      final val = int.parse(clean.length == 6 ? 'FF$clean' : clean, radix: 16);
      return Color(val);
    } catch (_) {
      return const Color(0xFFF5F5F5);
    }
  }

  static String _colorToHex(Color c) =>
      '#${c.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';

  @override
  List<Object?> get props => [id, uuid, name, profileId, isHome];
}
