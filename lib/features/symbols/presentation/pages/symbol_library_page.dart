import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/haptics.dart';
import '../../../boards/domain/entities/symbol.dart' as sym;
import '../../../boards/presentation/providers/board_provider.dart';
import '../../data/arasaac_service.dart';

// ── Providers ─────────────────────────────────────────────────────────────────

final _searchQueryProvider = StateProvider<String>((ref) => '');

final _searchResultsProvider =
    FutureProvider.autoDispose<List<ArasaacSymbol>>((ref) async {
  final query = ref.watch(_searchQueryProvider);
  if (query.isEmpty) {
    return ArasaacService.instance.lastUploaded(limit: 40);
  }
  return ArasaacService.instance.search(query, limit: 48);
});

// ── Page ──────────────────────────────────────────────────────────────────────

/// Browse the ARASAAC open pictogram library and import symbols into any board.
///
/// [boardId] — the target board to import symbols into. If null, symbols can
/// still be browsed but the import action is disabled.
class SymbolLibraryPage extends ConsumerStatefulWidget {
  final int? boardId;
  const SymbolLibraryPage({super.key, this.boardId});

  @override
  ConsumerState<SymbolLibraryPage> createState() => _SymbolLibraryPageState();
}

class _SymbolLibraryPageState extends ConsumerState<SymbolLibraryPage> {
  final TextEditingController _searchController = TextEditingController();
  final Set<int> _importing = {};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    ref.read(_searchQueryProvider.notifier).state = value;
  }

  Future<void> _importSymbol(ArasaacSymbol symbol) async {
    if (widget.boardId == null) return;
    if (_importing.contains(symbol.id)) return;

    setState(() => _importing.add(symbol.id));
    await AltHaptics.medium();

    try {
      final repo = ref.read(boardRepositoryProvider);
      // Find next free cell in the board
      final existing = await repo.getSymbolsForBoard(widget.boardId!);
      final occupied = {
        for (final s in existing) '${s.gridRow},${s.gridCol}',
      };
      var row = 0;
      var col = 0;
      const cols = 4;
      while (occupied.contains('$row,$col')) {
        col++;
        if (col >= cols) {
          col = 0;
          row++;
        }
      }
      await repo.createSymbol(
        boardId: widget.boardId!,
        label: _capitalise(symbol.label),
        imageUrl: symbol.imageUrl,
        gridRow: row,
        gridCol: col,
        backgroundColor: const Color(0xFF1565C0),
        textColor: Colors.white,
        action: sym.SymbolAction.speak,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('"${_capitalise(symbol.label)}" added to board'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to add: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _importing.remove(symbol.id));
    }
  }

  String _capitalise(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final resultsAsync = ref.watch(_searchResultsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Symbol Library'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: TextField(
              controller: _searchController,
              autofocus: false,
              textInputAction: TextInputAction.search,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search ARASAAC symbols…',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _searchController.clear();
                          _onSearchChanged('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHigh,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // ARASAAC attribution banner
          Container(
            width: double.infinity,
            color: theme.colorScheme.surfaceContainerHigh,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Text(
              'Symbols from ARASAAC — Aragonese Portal of AAC (arasaac.org) — CC BY-NC-SA 4.0',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ),

          if (widget.boardId != null)
            Container(
              width: double.infinity,
              color: theme.colorScheme.primaryContainer,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                'Tap a symbol to add it to your board',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ),

          Expanded(
            child: resultsAsync.when(
              loading: () => _ShimmerGrid(),
              error: (e, _) => _ErrorState(error: e.toString()),
              data: (symbols) => symbols.isEmpty
                  ? _EmptyState(query: ref.watch(_searchQueryProvider))
                  : _SymbolGrid(
                      symbols: symbols,
                      boardId: widget.boardId,
                      importing: _importing,
                      onImport: _importSymbol,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Symbol grid ───────────────────────────────────────────────────────────────

class _SymbolGrid extends StatelessWidget {
  final List<ArasaacSymbol> symbols;
  final int? boardId;
  final Set<int> importing;
  final void Function(ArasaacSymbol) onImport;

  const _SymbolGrid({
    required this.symbols,
    required this.boardId,
    required this.importing,
    required this.onImport,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(AppSpacing.base),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
      ),
      itemCount: symbols.length,
      itemBuilder: (context, i) => _SymbolTile(
        symbol: symbols[i],
        canImport: boardId != null,
        isImporting: importing.contains(symbols[i].id),
        onTap: boardId != null ? () => onImport(symbols[i]) : null,
      ),
    );
  }
}

class _SymbolTile extends StatefulWidget {
  final ArasaacSymbol symbol;
  final bool canImport;
  final bool isImporting;
  final VoidCallback? onTap;

  const _SymbolTile({
    required this.symbol,
    required this.canImport,
    required this.isImporting,
    this.onTap,
  });

  @override
  State<_SymbolTile> createState() => _SymbolTileState();
}

class _SymbolTileState extends State<_SymbolTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      button: widget.canImport,
      label: widget.symbol.label,
      hint: widget.canImport ? 'Add to board' : null,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.92 : 1.0,
          duration: const Duration(milliseconds: 80),
          child: Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              border: Border.all(
                color: theme.colorScheme.outlineVariant,
                width: 1.5,
              ),
            ),
            child: widget.isImporting
                ? const Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : Column(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: CachedNetworkImage(
                            imageUrl: widget.symbol.imageUrl,
                            fit: BoxFit.contain,
                            placeholder: (_, _) => const SizedBox.shrink(),
                            errorWidget: (_, _, _) => Icon(
                              Icons.image_not_supported_rounded,
                              color: theme.colorScheme.outlineVariant,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 1,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            widget.symbol.label,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              height: 1.1,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

// ── Shimmer loading grid ──────────────────────────────────────────────────────

class _ShimmerGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Shimmer.fromColors(
      baseColor: theme.colorScheme.surfaceContainerHigh,
      highlightColor: theme.colorScheme.surface,
      child: GridView.builder(
        padding: const EdgeInsets.all(AppSpacing.base),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
        ),
        itemCount: 20,
        itemBuilder: (_, _) => Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          ),
        ),
      ),
    );
  }
}

// ── States ────────────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final String query;
  const _EmptyState({required this.query});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          Icon(Icons.image_search_rounded,
              size: 64, color: theme.colorScheme.outlineVariant),
          Text(
            query.isEmpty ? 'Loading symbols…' : 'No results for "$query"',
            style: theme.textTheme.titleMedium
                ?.copyWith(color: theme.colorScheme.outline),
          ),
          if (query.isNotEmpty)
            Text(
              'Try a different search term',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.outline),
            ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String error;
  const _ErrorState({required this.error});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Icon(Icons.wifi_off_rounded,
                size: 64, color: theme.colorScheme.outlineVariant),
            Text(
              'Cannot reach symbol library',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            Text(
              'Check your internet connection to browse and import ARASAAC symbols.',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.outline),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
