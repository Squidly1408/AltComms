import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import '../../../../core/database/daos/symbols_dao.dart';

enum SymbolAction { speak, navigate, script, externalLink }

class Symbol extends Equatable {
  final int id;
  final String uuid;
  final int boardId;
  final String label;
  final String? imagePath;
  final String? imageUrl;
  final String? voiceText;
  final String? voiceId;
  final Color backgroundColor;
  final Color textColor;
  final Color? borderColor;
  final SymbolAction action;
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

  const Symbol({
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

  factory Symbol.fromRow(SymbolRow row) => Symbol(
        id: row.id,
        uuid: row.uuid,
        boardId: row.boardId,
        label: row.label,
        imagePath: row.imagePath,
        imageUrl: row.imageUrl,
        voiceText: row.voiceText,
        voiceId: row.voiceId,
        backgroundColor: _hexToColor(row.backgroundColor),
        textColor: _hexToColor(row.textColor),
        borderColor: row.borderColor != null ? _hexToColor(row.borderColor!) : null,
        action: _actionFromString(row.action),
        targetBoardId: row.targetBoardId,
        scriptAction: row.scriptAction,
        gridRow: row.gridRow,
        gridCol: row.gridCol,
        rowSpan: row.rowSpan,
        colSpan: row.colSpan,
        isVisible: row.isVisible,
        usageCount: row.usageCount,
        sortOrder: row.sortOrder,
        createdAt: row.createdAt,
        updatedAt: row.updatedAt,
      );

  SymbolRow toRow() => SymbolRow(
        id: id,
        uuid: uuid,
        boardId: boardId,
        label: label,
        imagePath: imagePath,
        imageUrl: imageUrl,
        voiceText: voiceText,
        voiceId: voiceId,
        backgroundColor: _colorToHex(backgroundColor),
        textColor: _colorToHex(textColor),
        borderColor: borderColor != null ? _colorToHex(borderColor!) : null,
        action: _actionToString(action),
        targetBoardId: targetBoardId,
        scriptAction: scriptAction,
        gridRow: gridRow,
        gridCol: gridCol,
        rowSpan: rowSpan,
        colSpan: colSpan,
        isVisible: isVisible,
        usageCount: usageCount,
        sortOrder: sortOrder,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

  String get speechText => voiceText?.isNotEmpty == true ? voiceText! : label;

  bool get isFolder => action == SymbolAction.navigate && targetBoardId != null;

  Symbol copyWith({
    String? label,
    String? imagePath,
    String? imageUrl,
    String? voiceText,
    String? voiceId,
    Color? backgroundColor,
    Color? textColor,
    Color? borderColor,
    SymbolAction? action,
    int? targetBoardId,
    String? scriptAction,
    int? gridRow,
    int? gridCol,
    int? rowSpan,
    int? colSpan,
    bool? isVisible,
    int? usageCount,
  }) =>
      Symbol(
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
        sortOrder: sortOrder,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
      );

  static Color _hexToColor(String hex) {
    try {
      final clean = hex.replaceAll('#', '').replaceAll('0x', '');
      final val = int.parse(clean.length == 6 ? 'FF$clean' : clean, radix: 16);
      return Color(val);
    } catch (_) {
      return const Color(0xFF1565C0);
    }
  }

  static String _colorToHex(Color c) =>
      '#${c.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';

  static SymbolAction _actionFromString(String s) => switch (s) {
        'navigate' => SymbolAction.navigate,
        'script' => SymbolAction.script,
        'external_link' => SymbolAction.externalLink,
        _ => SymbolAction.speak,
      };

  static String _actionToString(SymbolAction a) => switch (a) {
        SymbolAction.navigate => 'navigate',
        SymbolAction.script => 'script',
        SymbolAction.externalLink => 'external_link',
        SymbolAction.speak => 'speak',
      };

  @override
  List<Object?> get props => [id, uuid, boardId, label, gridRow, gridCol];
}
