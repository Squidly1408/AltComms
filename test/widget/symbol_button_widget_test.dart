import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:altcomms/features/boards/domain/entities/symbol.dart';
import 'package:altcomms/features/boards/presentation/widgets/symbol_button_widget.dart';
import 'package:altcomms/features/profiles/domain/entities/profile_settings.dart';

// ── Helper ────────────────────────────────────────────────────────────────────

Symbol makeSymbol({
  String label = 'Hello',
  String? imagePath,
  String? imageUrl,
}) {
  final now = DateTime(2024);
  return Symbol(
    id: 1,
    uuid: 'test-uuid',
    boardId: 1,
    label: label,
    imagePath: imagePath,
    imageUrl: imageUrl,
    backgroundColor: const Color(0xFF1565C0),
    textColor: Colors.white,
    action: SymbolAction.speak,
    gridRow: 0,
    gridCol: 0,
    rowSpan: 1,
    colSpan: 1,
    isVisible: true,
    usageCount: 0,
    sortOrder: 0,
    createdAt: now,
    updatedAt: now,
  );
}

Widget _wrap(Widget child) => ProviderScope(
      child: MaterialApp(
        home: Scaffold(body: Center(child: child)),
      ),
    );

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  group('SymbolButtonWidget', () {
    testWidgets('renders label text', (tester) async {
      await tester.pumpWidget(
        _wrap(SymbolButtonWidget(symbol: makeSymbol(label: 'Hello'), size: 80)),
      );
      expect(find.text('Hello'), findsOneWidget);
    });

    testWidgets('fires onTap callback', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        _wrap(
          SymbolButtonWidget(
            symbol: makeSymbol(),
            size: 80,
            onTap: () => tapped = true,
          ),
        ),
      );
      await tester.tap(find.byType(SymbolButtonWidget));
      expect(tapped, isTrue);
    });

    testWidgets('fires onLongPress callback', (tester) async {
      var longPressed = false;
      await tester.pumpWidget(
        _wrap(
          SymbolButtonWidget(
            symbol: makeSymbol(),
            size: 80,
            onLongPress: () => longPressed = true,
          ),
        ),
      );
      await tester.longPress(find.byType(SymbolButtonWidget));
      expect(longPressed, isTrue);
    });

    testWidgets('isHighlighted renders without error', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SymbolButtonWidget(
            symbol: makeSymbol(),
            size: 80,
            isHighlighted: true,
          ),
        ),
      );
      expect(find.byType(SymbolButtonWidget), findsOneWidget);
    });

    testWidgets('isEditMode renders edit overlay without error', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SymbolButtonWidget(
            symbol: makeSymbol(),
            size: 80,
            isEditMode: true,
          ),
        ),
      );
      expect(find.byIcon(Icons.edit_rounded), findsOneWidget);
    });

    testWidgets('showUsageCount shows badge when usageCount > 0',
        (tester) async {
      final now = DateTime(2024);
      final symbol = Symbol(
        id: 2,
        uuid: 'uuid-2',
        boardId: 1,
        label: 'Water',
        backgroundColor: const Color(0xFF1565C0),
        textColor: Colors.white,
        action: SymbolAction.speak,
        gridRow: 0,
        gridCol: 0,
        rowSpan: 1,
        colSpan: 1,
        isVisible: true,
        usageCount: 5,
        sortOrder: 0,
        createdAt: now,
        updatedAt: now,
      );

      await tester.pumpWidget(
        _wrap(
          SymbolButtonWidget(symbol: symbol, size: 100, showUsageCount: true),
        ),
      );
      expect(find.text('5'), findsOneWidget);
    });

    testWidgets('folder badge shows when symbol is a folder', (tester) async {
      final now = DateTime(2024);
      final folder = Symbol(
        id: 3,
        uuid: 'uuid-3',
        boardId: 1,
        label: 'Feelings',
        backgroundColor: const Color(0xFF1565C0),
        textColor: Colors.white,
        action: SymbolAction.navigate,
        targetBoardId: 99,
        gridRow: 0,
        gridCol: 0,
        rowSpan: 1,
        colSpan: 1,
        isVisible: true,
        usageCount: 0,
        sortOrder: 0,
        createdAt: now,
        updatedAt: now,
      );

      await tester.pumpWidget(
        _wrap(SymbolButtonWidget(symbol: folder, size: 100)),
      );
      expect(find.byIcon(Icons.folder_rounded), findsOneWidget);
    });

    testWidgets('LabelPosition.hidden hides label text', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SymbolButtonWidget(
            symbol: makeSymbol(label: 'Secret'),
            size: 80,
            labelPosition: LabelPosition.hidden,
          ),
        ),
      );
      // The widget renders, but the label text is suppressed.
      expect(find.text('Secret'), findsNothing);
    });

    testWidgets('different ButtonShape values render without error',
        (tester) async {
      for (final shape in ButtonShape.values) {
        await tester.pumpWidget(
          _wrap(
            SymbolButtonWidget(
              symbol: makeSymbol(),
              size: 80,
              buttonShape: shape,
            ),
          ),
        );
        expect(find.byType(SymbolButtonWidget), findsOneWidget,
            reason: 'ButtonShape.$shape should render');
      }
    });

    testWidgets('has Semantics button label matching symbol label',
        (tester) async {
      await tester.pumpWidget(
        _wrap(SymbolButtonWidget(symbol: makeSymbol(label: 'Yes'), size: 80)),
      );
      // The widget combines label + speechText as "label\nspeechText"
      final semantics = tester.getSemantics(find.byType(SymbolButtonWidget));
      expect(semantics.label, contains('Yes'));
    }, semanticsEnabled: true);
  });
}
