import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../boards/data/repositories/board_repository_impl.dart';
import '../../../boards/domain/entities/board.dart';
import '../../../boards/domain/entities/symbol.dart';

// ── Repository ─────────────────────────────────────────────────────────────

final boardRepositoryProvider = Provider<BoardRepository>((ref) {
  return BoardRepository(AppDatabase.instance);
});

// ── Board stack (navigation history) ──────────────────────────────────────

class BoardNavigationNotifier extends StateNotifier<List<Board>> {
  BoardNavigationNotifier() : super([]);

  void push(Board board) {
    // Avoid duplicate top-of-stack
    if (state.isNotEmpty && state.last.id == board.id) return;
    state = [...state, board];
  }

  void pop() {
    if (state.length <= 1) return;
    state = state.sublist(0, state.length - 1);
  }

  void popTo(Board board) {
    final idx = state.indexWhere((b) => b.id == board.id);
    if (idx >= 0) {
      state = state.sublist(0, idx + 1);
    }
  }

  void replaceWith(Board board) {
    state = [board];
  }

  Board? get current => state.isEmpty ? null : state.last;

  bool get canPop => state.length > 1;
}

final boardNavigationProvider =
    StateNotifierProvider<BoardNavigationNotifier, List<Board>>((ref) {
  return BoardNavigationNotifier();
});

// ── Symbols for active board ───────────────────────────────────────────────

class SymbolsNotifier extends StateNotifier<AsyncValue<List<Symbol>>> {
  final BoardRepository _repo;
  int? _boardId;

  SymbolsNotifier(this._repo) : super(const AsyncValue.loading());

  Future<void> load(int boardId) async {
    _boardId = boardId;
    state = const AsyncValue.loading();
    try {
      final symbols = await _repo.getSymbolsForBoard(boardId);
      state = AsyncValue.data(symbols);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> reload() async {
    if (_boardId != null) await load(_boardId!);
  }

  Future<void> incrementUsage(int symbolId) async {
    await _repo.incrementSymbolUsage(symbolId);
    // Update usage count in state without full reload
    state.whenData((symbols) {
      state = AsyncValue.data([
        for (final s in symbols)
          if (s.id == symbolId)
            s.copyWith(usageCount: s.usageCount + 1)
          else
            s,
      ]);
    });
  }
}

final symbolsProvider =
    StateNotifierProvider<SymbolsNotifier, AsyncValue<List<Symbol>>>((ref) {
  return SymbolsNotifier(ref.watch(boardRepositoryProvider));
});

// ── Board list for a profile ───────────────────────────────────────────────

final boardListProvider =
    FutureProvider.family<List<Board>, int>((ref, profileId) async {
  final repo = ref.watch(boardRepositoryProvider);
  return repo.getBoardsForProfile(profileId);
});

// ── Single board ───────────────────────────────────────────────────────────

final boardByIdProvider =
    FutureProvider.family<Board?, int>((ref, boardId) async {
  final repo = ref.watch(boardRepositoryProvider);
  return repo.getBoardById(boardId);
});
