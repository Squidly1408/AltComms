import 'package:flutter/material.dart';

import '../../domain/entities/board.dart';
import '../../domain/entities/symbol.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../features/profiles/domain/entities/profile_settings.dart';
import 'symbol_button_widget.dart';

/// Renders a symbol grid for a given board.
///
/// Pass [buttonShape], [labelPosition], and [gap] from the active profile's
/// [ProfileSettings] to match the user's personal preferences.
class SymbolGrid extends StatelessWidget {
  final Board board;
  final List<Symbol> symbols;
  final void Function(Symbol) onSymbolTap;
  final void Function(Symbol)? onSymbolLongPress;
  final bool isEditMode;
  final bool showUsageCount;
  final int? highlightedSymbolId;
  final ButtonShape buttonShape;
  final LabelPosition labelPosition;
  final double? gap;

  const SymbolGrid({
    super.key,
    required this.board,
    required this.symbols,
    required this.onSymbolTap,
    this.onSymbolLongPress,
    this.isEditMode = false,
    this.showUsageCount = false,
    this.highlightedSymbolId,
    this.buttonShape = ButtonShape.rounded,
    this.labelPosition = LabelPosition.bottom,
    this.gap,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = board.columns;
        final rows = board.rows;
        final g = gap ?? AppSpacing.symbolGridGap;

        final cellW = (constraints.maxWidth - g * (cols + 1)) / cols;
        final cellH = (constraints.maxHeight - g * (rows + 1)) / rows;
        final cellSize = cellW < cellH ? cellW : cellH;

        final Map<(int, int), Symbol> cellMap = {
          for (final s in symbols) (s.gridRow, s.gridCol): s,
        };

        return SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Padding(
            padding: EdgeInsets.all(g),
            child: Column(
              spacing: g,
              children: List.generate(rows, (row) {
                return Row(
                  spacing: g,
                  children: List.generate(cols, (col) {
                    final symbol = cellMap[(row, col)];

                    if (symbol == null) {
                      return _EmptyCell(
                        size: cellSize,
                        isEditMode: isEditMode,
                        buttonShape: buttonShape,
                        onTap: isEditMode
                            ? () => _onEmptyCellTap(context, row, col)
                            : null,
                      );
                    }

                    // Skip overflow cells occupied by a spanning symbol
                    if (symbol.gridRow != row || symbol.gridCol != col) {
                      return const SizedBox.shrink();
                    }

                    final w = cellSize * symbol.colSpan + g * (symbol.colSpan - 1);
                    final h = cellSize * symbol.rowSpan + g * (symbol.rowSpan - 1);
                    final displaySize = w < h ? w : h;

                    return SizedBox(
                      width: w,
                      height: h,
                      child: SymbolButtonWidget(
                        symbol: symbol,
                        size: displaySize,
                        onTap: () => onSymbolTap(symbol),
                        onLongPress: onSymbolLongPress != null
                            ? () => onSymbolLongPress!(symbol)
                            : null,
                        isHighlighted: highlightedSymbolId == symbol.id,
                        isEditMode: isEditMode,
                        showUsageCount: showUsageCount,
                        buttonShape: buttonShape,
                        labelPosition: labelPosition,
                      ),
                    );
                  }),
                );
              }),
            ),
          ),
        );
      },
    );
  }

  void _onEmptyCellTap(BuildContext context, int row, int col) {
    // Handled by parent via onSymbolLongPress or edit mode callbacks
  }
}

// ── Empty cell ─────────────────────────────────────────────────────────────

class _EmptyCell extends StatelessWidget {
  final double size;
  final bool isEditMode;
  final VoidCallback? onTap;
  final ButtonShape buttonShape;

  const _EmptyCell({
    required this.size,
    required this.isEditMode,
    required this.buttonShape,
    this.onTap,
  });

  BorderRadius _radius() => switch (buttonShape) {
        ButtonShape.sharp => BorderRadius.circular(AppSpacing.radiusSm),
        ButtonShape.rounded => BorderRadius.circular(AppSpacing.radiusLg),
        ButtonShape.bubbly => BorderRadius.circular(20),
        ButtonShape.soft => BorderRadius.circular(size * 0.28),
        ButtonShape.circle => BorderRadius.circular(size / 2),
      };

  @override
  Widget build(BuildContext context) {
    if (!isEditMode) {
      return SizedBox(width: size, height: size);
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: _radius(),
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
            width: 1.5,
          ),
        ),
        child: Center(
          child: Icon(
            Icons.add_rounded,
            color: Theme.of(context).colorScheme.outline,
            size: size * 0.3,
          ),
        ),
      ),
    );
  }
}
