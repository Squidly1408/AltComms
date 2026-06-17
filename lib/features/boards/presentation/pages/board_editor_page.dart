import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/constants/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../core/utils/logger.dart';
import '../../../profiles/presentation/providers/profile_settings_provider.dart';
import '../../domain/entities/board.dart';
import '../../domain/entities/symbol.dart';
import '../providers/board_provider.dart';
import '../widgets/symbol_button_widget.dart';

/// Full board editor.
///
/// - Long-press any symbol → edit/delete sheet
/// - Tap any empty cell → add symbol sheet
/// - FAB → board settings (name, columns, background)
/// - App bar action → open symbol library for this board
class BoardEditorPage extends ConsumerStatefulWidget {
  final int boardId;
  const BoardEditorPage({super.key, required this.boardId});

  @override
  ConsumerState<BoardEditorPage> createState() => _BoardEditorPageState();
}

class _BoardEditorPageState extends ConsumerState<BoardEditorPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(symbolsProvider.notifier).load(widget.boardId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final boardAsync = ref.watch(boardByIdProvider(widget.boardId));
    final symbolsAsync = ref.watch(symbolsProvider);

    return boardAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Error')),
        body: Center(child: Text('$e')),
      ),
      data: (board) {
        if (board == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Board not found')),
          );
        }
        return _EditorScaffold(
          board: board,
          symbolsAsync: symbolsAsync,
        );
      },
    );
  }
}

class _EditorScaffold extends ConsumerWidget {
  final Board board;
  final AsyncValue<List<Symbol>> symbolsAsync;

  const _EditorScaffold({
    required this.board,
    required this.symbolsAsync,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text(board.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.image_search_rounded),
            tooltip: 'Symbol library',
            onPressed: () => context.pushNamed(
              RouteNames.symbolLibrary,
              queryParameters: {'boardId': '${board.id}'},
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings_rounded),
            tooltip: 'Board settings',
            onPressed: () => _showBoardSettings(context, ref, board),
          ),
        ],
      ),
      body: symbolsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (symbols) => _EditGrid(board: board, symbols: symbols),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddSymbolSheet(context, ref, board, symbolsAsync.valueOrNull ?? []),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add symbol'),
      ),
    );
  }

  void _showBoardSettings(BuildContext context, WidgetRef ref, Board board) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _BoardSettingsSheet(board: board),
    );
  }

  void _showAddSymbolSheet(
      BuildContext context, WidgetRef ref, Board board, List<Symbol> symbols) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AddSymbolSheet(board: board, existingSymbols: symbols),
    );
  }
}

// ── Edit grid ─────────────────────────────────────────────────────────────────

class _EditGrid extends ConsumerWidget {
  final Board board;
  final List<Symbol> symbols;

  const _EditGrid({required this.board, required this.symbols});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cols = board.columns;
    final rows = board.rows;

    // Build a 2D map of occupied cells
    final occupied = <String, Symbol>{};
    for (final s in symbols) {
      occupied['${s.gridRow},${s.gridCol}'] = s;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final cellSize = (constraints.maxWidth - (cols + 1) * AppSpacing.sm) / cols;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            children: List.generate(rows, (r) {
              return Row(
                children: List.generate(cols, (c) {
                  final sym = occupied['$r,$c'];
                  return Padding(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    child: sym != null
                        ? _EditableSymbol(
                            symbol: sym,
                            size: cellSize,
                            board: board,
                            existingSymbols: symbols,
                          )
                        : _EmptyCell(
                            size: cellSize,
                            board: board,
                            gridRow: r,
                            gridCol: c,
                            existingSymbols: symbols,
                          ),
                  );
                }),
              );
            }),
          ),
        );
      },
    );
  }
}

// ── Editable symbol ───────────────────────────────────────────────────────────

class _EditableSymbol extends ConsumerWidget {
  final Symbol symbol;
  final double size;
  final Board board;
  final List<Symbol> existingSymbols;

  const _EditableSymbol({
    required this.symbol,
    required this.size,
    required this.board,
    required this.existingSymbols,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileSettings = ref.watch(profileSettingsProvider);
    return SymbolButtonWidget(
      symbol: symbol,
      size: size,
      isEditMode: true,
      buttonShape: profileSettings.buttonShape,
      labelPosition: profileSettings.labelPosition,
      onTap: () => _showEditSheet(context, ref),
      onLongPress: () => _showEditSheet(context, ref),
    );
  }

  void _showEditSheet(BuildContext context, WidgetRef ref) {
    AltHaptics.medium();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _EditSymbolSheet(
        symbol: symbol,
        board: board,
        existingSymbols: existingSymbols,
      ),
    );
  }
}

// ── Empty cell ────────────────────────────────────────────────────────────────

class _EmptyCell extends StatelessWidget {
  final double size;
  final Board board;
  final int gridRow;
  final int gridCol;
  final List<Symbol> existingSymbols;

  const _EmptyCell({
    required this.size,
    required this.board,
    required this.gridRow,
    required this.gridCol,
    required this.existingSymbols,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: 'Empty cell, tap to add symbol',
      child: GestureDetector(
        onTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          builder: (_) => _AddSymbolSheet(
            board: board,
            existingSymbols: existingSymbols,
            presetRow: gridRow,
            presetCol: gridCol,
          ),
        ),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            border: Border.all(
              color: theme.colorScheme.outlineVariant,
              style: BorderStyle.solid,
              width: 1.5,
            ),
          ),
          child: Center(
            child: Icon(
              Icons.add_rounded,
              color: theme.colorScheme.outlineVariant,
              size: size * 0.35,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Add symbol sheet ──────────────────────────────────────────────────────────

class _AddSymbolSheet extends ConsumerStatefulWidget {
  final Board board;
  final List<Symbol> existingSymbols;
  final int? presetRow;
  final int? presetCol;

  const _AddSymbolSheet({
    required this.board,
    required this.existingSymbols,
    this.presetRow,
    this.presetCol,
  });

  @override
  ConsumerState<_AddSymbolSheet> createState() => _AddSymbolSheetState();
}

class _AddSymbolSheetState extends ConsumerState<_AddSymbolSheet> {
  final _labelController = TextEditingController();
  final _speechController = TextEditingController();
  SymbolAction _action = SymbolAction.speak;
  Color _bgColor = const Color(0xFF1565C0);
  bool _saving = false;
  String? _imagePath;

  static const _categoryColors = [
    (Color(0xFFF9A825), 'People'),
    (Color(0xFF2E7D32), 'Verbs'),
    (Color(0xFF1565C0), 'Descriptors'),
    (Color(0xFFE65100), 'Nouns'),
    (Color(0xFF6A1B9A), 'Social'),
    (Color(0xFF00695C), 'Places'),
    (Color(0xFF37474F), 'Other'),
  ];

  @override
  void dispose() {
    _labelController.dispose();
    _speechController.dispose();
    super.dispose();
  }

  int _nextRow() {
    if (widget.presetRow != null) return widget.presetRow!;
    final occupied = {
      for (final s in widget.existingSymbols) '${s.gridRow},${s.gridCol}',
    };
    var r = 0;
    var c = 0;
    while (occupied.contains('$r,$c')) {
      c++;
      if (c >= widget.board.columns) {
        c = 0;
        r++;
      }
    }
    return r;
  }

  int _nextCol() {
    if (widget.presetCol != null) return widget.presetCol!;
    final occupied = {
      for (final s in widget.existingSymbols) '${s.gridRow},${s.gridCol}',
    };
    var r = 0;
    var c = 0;
    while (occupied.contains('$r,$c')) {
      c++;
      if (c >= widget.board.columns) {
        c = 0;
        r++;
      }
    }
    return c;
  }

  Future<void> _save() async {
    final label = _labelController.text.trim();
    if (label.isEmpty) return;
    setState(() => _saving = true);

    final repo = ref.read(boardRepositoryProvider);
    await repo.createSymbol(
      boardId: widget.board.id,
      label: label,
      voiceText: _speechController.text.trim().isEmpty
          ? null
          : _speechController.text.trim(),
      imagePath: _imagePath,
      backgroundColor: _bgColor,
      textColor: Colors.white,
      action: _action,
      gridRow: _nextRow(),
      gridCol: _nextCol(),
    );

    ref.read(symbolsProvider.notifier).load(widget.board.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              'Add Symbol',
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),

            // Photo picker
            _SymbolPhotoPicker(
              imagePath: _imagePath,
              onChanged: (p) => setState(() => _imagePath = p),
            ),

            TextField(
              controller: _labelController,
              autofocus: _imagePath == null,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Label (shown on tile)',
                border: OutlineInputBorder(),
              ),
            ),
            TextField(
              controller: _speechController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Speech text (optional — defaults to label)',
                border: OutlineInputBorder(),
              ),
            ),

            // Action type
            SegmentedButton<SymbolAction>(
              segments: const [
                ButtonSegment(
                  value: SymbolAction.speak,
                  label: Text('Speak'),
                  icon: Icon(Icons.volume_up_rounded),
                ),
                ButtonSegment(
                  value: SymbolAction.navigate,
                  label: Text('Folder'),
                  icon: Icon(Icons.folder_rounded),
                ),
              ],
              selected: {_action},
              onSelectionChanged: (s) =>
                  setState(() => _action = s.first),
            ),

            // Category colour
            Text('Colour',
                style: theme.textTheme.labelLarge
                    ?.copyWith(fontWeight: FontWeight.w600)),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _categoryColors.map((pair) {
                final selected = _bgColor == pair.$1;
                return Semantics(
                  button: true,
                  label: pair.$2,
                  selected: selected,
                  child: GestureDetector(
                    onTap: () => setState(() => _bgColor = pair.$1),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: pair.$1,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected ? Colors.white : Colors.transparent,
                          width: 3,
                        ),
                        boxShadow: selected
                            ? [BoxShadow(color: pair.$1.withAlpha(0x66), blurRadius: 6)]
                            : null,
                      ),
                      child: selected
                          ? const Icon(Icons.check_rounded,
                              color: Colors.white, size: 20)
                          : null,
                    ),
                  ),
                );
              }).toList(),
            ),

            Row(
              spacing: 12,
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child:
                                CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Add'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Edit symbol sheet ─────────────────────────────────────────────────────────

class _EditSymbolSheet extends ConsumerStatefulWidget {
  final Symbol symbol;
  final Board board;
  final List<Symbol> existingSymbols;

  const _EditSymbolSheet({
    required this.symbol,
    required this.board,
    required this.existingSymbols,
  });

  @override
  ConsumerState<_EditSymbolSheet> createState() => _EditSymbolSheetState();
}

class _EditSymbolSheetState extends ConsumerState<_EditSymbolSheet> {
  late final TextEditingController _labelController;
  late final TextEditingController _speechController;
  late Color _bgColor;
  late SymbolAction _action;
  String? _imagePath;
  bool _saving = false;

  static const _categoryColors = [
    Color(0xFFF9A825), Color(0xFF2E7D32), Color(0xFF1565C0),
    Color(0xFFE65100), Color(0xFF6A1B9A), Color(0xFF00695C), Color(0xFF37474F),
  ];

  @override
  void initState() {
    super.initState();
    _labelController = TextEditingController(text: widget.symbol.label);
    _speechController =
        TextEditingController(text: widget.symbol.voiceText ?? '');
    _bgColor = widget.symbol.backgroundColor;
    _action = widget.symbol.action;
    _imagePath = widget.symbol.imagePath;
  }

  @override
  void dispose() {
    _labelController.dispose();
    _speechController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final label = _labelController.text.trim();
    if (label.isEmpty) return;
    setState(() => _saving = true);

    final repo = ref.read(boardRepositoryProvider);
    await repo.updateSymbol(
      widget.symbol.copyWith(
        label: label,
        voiceText: _speechController.text.trim().isEmpty
            ? null
            : _speechController.text.trim(),
        imagePath: _imagePath,
        backgroundColor: _bgColor,
        action: _action,
      ),
    );

    ref.read(symbolsProvider.notifier).load(widget.board.id);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete symbol?'),
        content: Text('"${widget.symbol.label}" will be removed from this board.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final repo = ref.read(boardRepositoryProvider);
    await repo.deleteSymbol(widget.symbol.id);
    ref.read(symbolsProvider.notifier).load(widget.board.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Edit Symbol',
                    style: theme.textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.delete_rounded,
                      color: theme.colorScheme.error),
                  tooltip: 'Delete symbol',
                  onPressed: _delete,
                ),
              ],
            ),
            _SymbolPhotoPicker(
              imagePath: _imagePath,
              onChanged: (p) => setState(() => _imagePath = p),
            ),
            TextField(
              controller: _labelController,
              autofocus: false,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Label',
                border: OutlineInputBorder(),
              ),
            ),
            TextField(
              controller: _speechController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Speech text (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            SegmentedButton<SymbolAction>(
              segments: const [
                ButtonSegment(
                  value: SymbolAction.speak,
                  label: Text('Speak'),
                  icon: Icon(Icons.volume_up_rounded),
                ),
                ButtonSegment(
                  value: SymbolAction.navigate,
                  label: Text('Folder'),
                  icon: Icon(Icons.folder_rounded),
                ),
              ],
              selected: {_action},
              onSelectionChanged: (s) =>
                  setState(() => _action = s.first),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _categoryColors.map((c) {
                final selected = _bgColor == c;
                return GestureDetector(
                  onTap: () => setState(() => _bgColor = c),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: c,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected ? Colors.white : Colors.transparent,
                        width: 3,
                      ),
                    ),
                    child: selected
                        ? const Icon(Icons.check_rounded,
                            color: Colors.white, size: 20)
                        : null,
                  ),
                );
              }).toList(),
            ),
            Row(
              spacing: 12,
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child:
                                CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Shared photo picker widget ─────────────────────────────────────────────────

class _SymbolPhotoPicker extends StatefulWidget {
  final String? imagePath;
  final ValueChanged<String?> onChanged;

  const _SymbolPhotoPicker({
    required this.imagePath,
    required this.onChanged,
  });

  @override
  State<_SymbolPhotoPicker> createState() => _SymbolPhotoPickerState();
}

class _SymbolPhotoPickerState extends State<_SymbolPhotoPicker> {
  bool _picking = false;

  Future<void> _pick() async {
    setState(() => _picking = true);
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (picked == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final imagesDir = Directory('${dir.path}/symbol_images');
      await imagesDir.create(recursive: true);
      final filename = 'sym_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final dest = '${imagesDir.path}/$filename';
      await File(picked.path).copy(dest);
      widget.onChanged(dest);
    } catch (e) {
      AppLogger.warning('Symbol image pick failed: $e');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasImage = widget.imagePath != null;

    return Row(
      spacing: 12,
      children: [
        GestureDetector(
          onTap: _picking ? null : _pick,
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              border: Border.all(
                color: hasImage
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outlineVariant,
                width: hasImage ? 2 : 1.5,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: _picking
                ? const Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : hasImage
                    ? Image.file(
                        File(widget.imagePath!),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Icon(
                          Icons.broken_image_rounded,
                          color: theme.colorScheme.outline,
                        ),
                      )
                    : Icon(
                        Icons.add_photo_alternate_rounded,
                        color: theme.colorScheme.outline,
                        size: 32,
                      ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _picking ? null : _pick,
                icon: const Icon(Icons.photo_library_rounded, size: 18),
                label: const Text('Choose photo'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                ),
              ),
              if (hasImage)
                TextButton.icon(
                  onPressed: () => widget.onChanged(null),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Remove photo'),
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Board settings sheet ──────────────────────────────────────────────────────

class _BoardSettingsSheet extends ConsumerStatefulWidget {
  final Board board;
  const _BoardSettingsSheet({required this.board});

  @override
  ConsumerState<_BoardSettingsSheet> createState() =>
      _BoardSettingsSheetState();
}

class _BoardSettingsSheetState extends ConsumerState<_BoardSettingsSheet> {
  late final TextEditingController _nameController;
  late int _columns;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.board.name);
    _columns = widget.board.columns;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    setState(() => _saving = true);
    final repo = ref.read(boardRepositoryProvider);
    await repo.updateBoard(
      widget.board.copyWith(name: name, columns: _columns),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              'Board Settings',
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            TextField(
              controller: _nameController,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Board name',
                border: OutlineInputBorder(),
              ),
            ),
            Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Text('Columns: $_columns',
                      style: theme.textTheme.bodyLarge),
                ),
                Slider(
                  value: _columns.toDouble(),
                  min: 2,
                  max: 8,
                  divisions: 6,
                  label: '$_columns',
                  onChanged: (v) => setState(() => _columns = v.round()),
                ),
              ],
            ),
            Row(
              spacing: 12,
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
