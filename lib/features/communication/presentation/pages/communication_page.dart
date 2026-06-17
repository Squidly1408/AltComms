import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/haptics.dart';
import '../../../boards/domain/entities/board.dart';
import '../../../boards/domain/entities/symbol.dart';
import '../../../boards/presentation/providers/board_provider.dart';
import '../../../boards/presentation/widgets/symbol_grid.dart';
import '../../../profiles/domain/entities/profile.dart';
import '../../../profiles/presentation/providers/profiles_provider.dart';
import '../../../settings/presentation/providers/scanning_provider.dart';
import '../providers/communication_provider.dart';
import '../widgets/board_breadcrumb.dart';
import '../widgets/message_bar.dart';
import '../../../prediction/presentation/widgets/prediction_bar.dart';
import '../../../prediction/data/prediction_engine.dart';
import '../../../profiles/presentation/providers/profile_settings_provider.dart';
import '../../../quick_phrases/presentation/providers/quick_phrases_provider.dart';
import '../../../tts/data/tts_service.dart';
import '../../../../shared/presentation/widgets/error_view.dart';
import '../../../../shared/presentation/widgets/loading_indicator.dart';

enum InputMode { symbols, keyboard }

/// The primary AAC communication screen.
///
/// Layout (portrait):
///   ┌─────────────────────────────────┐
///   │  AppBar (profile + settings)    │
///   ├─────────────────────────────────┤
///   │  MessageBar (72px)              │
///   ├─────────────────────────────────┤
///   │  BoardBreadcrumb (conditional)  │
///   ├─────────────────────────────────┤
///   │  SymbolGrid (flex: 1)           │
///   ├─────────────────────────────────┤
///   │  QuickPhrasesBar (60px)         │
///   └─────────────────────────────────┘
class CommunicationPage extends ConsumerStatefulWidget {
  const CommunicationPage({super.key});

  @override
  ConsumerState<CommunicationPage> createState() => _CommunicationPageState();
}

class _CommunicationPageState extends ConsumerState<CommunicationPage> {
  int _scanIndex = 0;
  Timer? _scanTimer;
  InputMode _activeMode = InputMode.symbols;
  final TextEditingController _keyboardController = TextEditingController();
  final FocusNode _keyboardFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _loadHomeBoard();
  }

  @override
  void dispose() {
    _scanTimer?.cancel();
    _keyboardController.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadHomeBoard() async {
    final profileAsync = ref.read(activeProfileProvider);
    profileAsync.whenData((profile) async {
      if (profile == null) return;

      final repo = ref.read(boardRepositoryProvider);
      final homeBoard = await repo.getHomeBoard(profile.id);

      if (homeBoard != null && mounted) {
        ref.read(boardNavigationProvider.notifier).replaceWith(homeBoard);
        ref.read(symbolsProvider.notifier).load(homeBoard.id);
      }
    });
  }

  Future<void> _onSymbolTap(Symbol symbol) async {
    final boardNav = ref.read(boardNavigationProvider.notifier);
    final symbols = ref.read(symbolsProvider.notifier);

    switch (symbol.action) {
      case SymbolAction.speak:
        await ref.read(messageBarProvider.notifier).addSymbol(symbol);
        await ref.read(symbolsProvider.notifier).incrementUsage(symbol.id);
        PredictionEngine.instance.recordWord(symbol.speechText);

      case SymbolAction.navigate:
        if (symbol.targetBoardId != null) {
          if (ref.read(hapticsEnabledProvider)) {
            await AltHaptics.medium();
          }
          final repo = ref.read(boardRepositoryProvider);
          final targetBoard = await repo.getBoardById(symbol.targetBoardId!);
          if (targetBoard != null && mounted) {
            boardNav.push(targetBoard);
            await symbols.load(targetBoard.id);
          }
        }

      case SymbolAction.script:
        // Script actions handled in v1.1
        break;

      case SymbolAction.externalLink:
        break;
    }
  }

  Future<void> _onBackPressed() async {
    final nav = ref.read(boardNavigationProvider.notifier);
    if (nav.canPop) {
      if (ref.read(hapticsEnabledProvider)) await AltHaptics.selectionClick();
      nav.pop();
      final currentBoard = ref.read(boardNavigationProvider).lastOrNull;
      if (currentBoard != null) {
        await ref.read(symbolsProvider.notifier).load(currentBoard.id);
      }
    }
  }

  void _startScanTimer(int intervalMs) {
    _scanTimer?.cancel();
    _scanTimer = Timer.periodic(Duration(milliseconds: intervalMs), (_) {
      final symbols = ref.read(symbolsProvider).valueOrNull ?? [];
      if (symbols.isNotEmpty && mounted) {
        setState(() => _scanIndex = (_scanIndex + 1) % symbols.length);
      }
    });
  }

  void _stopScanTimer() {
    _scanTimer?.cancel();
    _scanTimer = null;
  }

  void _selectCurrentSymbol() {
    final symbols = ref.read(symbolsProvider).valueOrNull ?? [];
    if (symbols.isEmpty) return;
    _onSymbolTap(symbols[_scanIndex % symbols.length]);
  }

  void _showProfileSwitcher(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _ProfileSwitcherSheet(
        onSwitched: () {
          // Reload home board after profile switch
          _loadHomeBoard();
          Navigator.of(context).pop();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(activeProfileProvider);
    final boardStack = ref.watch(boardNavigationProvider);
    final currentBoard = boardStack.lastOrNull;

    final scanSettings = ref.watch(scanningSettingsProvider).valueOrNull;
    final symbols = ref.watch(symbolsProvider).valueOrNull ?? [];

    // Reset scan index on board change
    ref.listen<List<Board>>(boardNavigationProvider, (prev, next) {
      if (next.lastOrNull?.id != prev?.lastOrNull?.id) {
        setState(() => _scanIndex = 0);
      }
    });

    // Start/stop scan timer on input method change
    ref.listen<AsyncValue<ScanningSettings>>(scanningSettingsProvider,
        (prev, next) {
      final method = next.valueOrNull?.inputMethod;
      if (method == InputMethod.scan) {
        _startScanTimer(next.valueOrNull?.intervalMs ?? 800);
      } else {
        _stopScanTimer();
      }
    });

    final isScanning = scanSettings?.inputMethod == InputMethod.scan;
    final scannedId = isScanning && symbols.isNotEmpty
        ? symbols[_scanIndex % symbols.length].id
        : null;

    final isKeyboardMode = _activeMode == InputMode.keyboard;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      appBar: _CommunicationAppBar(
        profile: profileAsync.valueOrNull,
        canPop: boardStack.length > 1,
        onBack: _onBackPressed,
        onProfileTap: () => _showProfileSwitcher(context),
        isScanning: isScanning,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _activeMode.index,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        height: 64,
        onDestinationSelected: (i) {
          setState(() {
            _activeMode = InputMode.values[i];
            if (_activeMode == InputMode.keyboard) {
              _stopScanTimer();
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _keyboardFocusNode.requestFocus();
              });
            }
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'Symbols',
          ),
          NavigationDestination(
            icon: Icon(Icons.keyboard_outlined),
            selectedIcon: Icon(Icons.keyboard_rounded),
            label: 'Keyboard',
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              const MessageBar(),
              const PredictionBar(),
              if (!isKeyboardMode) const BoardBreadcrumb(),
              Expanded(
                child: isKeyboardMode
                    ? _InlineKeyboard(
                        controller: _keyboardController,
                        focusNode: _keyboardFocusNode,
                      )
                    : (currentBoard == null
                        ? const AltLoadingIndicator(message: 'Loading board…')
                        : _BoardContent(
                            board: currentBoard,
                            onSymbolTap: _onSymbolTap,
                            highlightedSymbolId: scannedId,
                          )),
              ),
              if (!isKeyboardMode)
                _QuickPhrasesBar(profile: profileAsync.valueOrNull),
            ],
          ),
          // Scan SELECT button (only in symbols mode)
          if (isScanning && !isKeyboardMode)
            Positioned(
              left: 16,
              right: 16,
              bottom: AppSpacing.quickPhraseBarHeight + 16,
              child: SafeArea(
                child: FilledButton.icon(
                  onPressed: _selectCurrentSymbol,
                  icon: const Icon(Icons.touch_app_rounded, size: 28),
                  label: const Text(
                    'SELECT',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5),
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 64),
                    backgroundColor: Colors.green.shade700,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── App bar ────────────────────────────────────────────────────────────────

class _CommunicationAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final Profile? profile;
  final bool canPop;
  final VoidCallback onBack;
  final VoidCallback? onProfileTap;
  final bool isScanning;

  const _CommunicationAppBar({
    required this.profile,
    required this.canPop,
    required this.onBack,
    required this.isScanning,
    this.onProfileTap,
  });

  @override
  Size get preferredSize => Size.fromHeight(
        AppSpacing.appBarHeight + (isScanning ? 28.0 : 0.0),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppBar(
      bottom: isScanning
          ? PreferredSize(
              preferredSize: const Size.fromHeight(28),
              child: Container(
                width: double.infinity,
                color: Colors.orange.shade800,
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 6,
                  children: [
                    Icon(Icons.swap_horiz_rounded,
                        size: 14, color: Colors.white),
                    Text(
                      'SCANNING ACTIVE — tap SELECT to choose',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5),
                    ),
                  ],
                ),
              ),
            )
          : null,
      leading: canPop
          ? Semantics(
              button: true,
              label: 'Go back',
              child: IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: onBack,
                tooltip: 'Back',
              ),
            )
          : null,
      title: Row(
        children: [
          if (profile != null) ...[
            InkWell(
              onTap: onProfileTap,
              borderRadius: BorderRadius.circular(16),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Text(
                  profile!.name.characters.firstOrNull?.toUpperCase() ?? '?',
                  style: TextStyle(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              profile!.name,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ] else
            Text('AltComms', style: theme.textTheme.titleMedium),
        ],
      ),
      actions: [
        Semantics(
          button: true,
          label: 'Emergency communication',
          child: IconButton(
            icon: const Icon(Icons.emergency_rounded, color: Colors.red),
            tooltip: 'Emergency',
            onPressed: () => context.pushNamed(RouteNames.emergency),
          ),
        ),
        Semantics(
          button: true,
          label: 'Tools and features',
          child: IconButton(
            icon: const Icon(Icons.apps_rounded),
            tooltip: 'Tools',
            onPressed: () => _CommunicationToolsSheet.show(context),
          ),
        ),
        Semantics(
          button: true,
          label: 'Settings',
          child: IconButton(
            icon: const Icon(Icons.settings_rounded),
            tooltip: 'Settings',
            onPressed: () => context.pushNamed(RouteNames.settings),
          ),
        ),
      ],
    );
  }
}

// ── Board content ──────────────────────────────────────────────────────────

class _BoardContent extends ConsumerWidget {
  final Board board;
  final void Function(Symbol) onSymbolTap;
  final int? highlightedSymbolId;

  const _BoardContent({
    required this.board,
    required this.onSymbolTap,
    this.highlightedSymbolId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final symbolsAsync = ref.watch(symbolsProvider);
    final profileSettings = ref.watch(profileSettingsProvider);

    return symbolsAsync.when(
      loading: () => const AltLoadingIndicator(),
      error: (e, _) => AltErrorView(
        message: e.toString(),
        onRetry: () => ref.read(symbolsProvider.notifier).load(board.id),
      ),
      data: (symbols) {
        if (symbols.isEmpty) {
          return _EmptyBoard(board: board);
        }

        return SymbolGrid(
          board: board,
          symbols: symbols,
          onSymbolTap: onSymbolTap,
          buttonShape: profileSettings.buttonShape,
          labelPosition: profileSettings.labelPosition,
          gap: profileSettings.gridGap,
          highlightedSymbolId: highlightedSymbolId,
        );
      },
    );
  }
}

class _EmptyBoard extends StatelessWidget {
  final Board board;

  const _EmptyBoard({required this.board});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          Icon(Icons.grid_view_rounded, size: 64,
              color: theme.colorScheme.outlineVariant),
          Text(
            '${board.name} is empty',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
          FilledButton.tonalIcon(
            onPressed: () => context.pushNamed(
              RouteNames.boardEditor,
              pathParameters: {'boardId': board.id.toString()},
            ),
            icon: const Icon(Icons.edit_rounded),
            label: const Text('Edit Board'),
          ),
        ],
      ),
    );
  }
}

// ── Quick phrases bar ──────────────────────────────────────────────────────

class _QuickPhrasesBar extends ConsumerWidget {
  final Profile? profile;

  const _QuickPhrasesBar({this.profile});

  static const _starters = [
    'I want', 'I need', 'I feel', 'Can I have',
    'Please', 'Thank you', 'Help me', 'Wait',
    'All done', 'Not now', "I don't know", 'Yes please',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final savedAsync = ref.watch(quickPhrasesProvider);
    final saved = savedAsync.valueOrNull ?? [];

    // Saved phrases first, then starter phrases not already covered
    final savedTexts = saved.map((p) => p.text).toSet();
    final chips = [
      ...saved.map((p) => (text: p.text, isEmergency: p.isEmergency)),
      ..._starters
          .where((s) => !savedTexts.contains(s))
          .map((s) => (text: s, isEmergency: false)),
    ];

    return Container(
      height: AppSpacing.quickPhraseBarHeight,
      color: theme.colorScheme.surface,
      child: Column(
        children: [
          Divider(height: 1, color: theme.colorScheme.outlineVariant),
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              itemCount: chips.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) => _QuickPhraseChip(
                text: chips[i].text,
                isEmergency: chips[i].isEmergency,
                onTap: () async {
                  await ref
                      .read(messageBarProvider.notifier)
                      .addText(chips[i].text);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickPhraseChip extends StatelessWidget {
  final String text;
  final bool isEmergency;
  final VoidCallback onTap;

  const _QuickPhraseChip({
    required this.text,
    required this.onTap,
    this.isEmergency = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = isEmergency
        ? theme.colorScheme.errorContainer
        : theme.colorScheme.secondaryContainer;
    final fg = isEmergency
        ? theme.colorScheme.onErrorContainer
        : theme.colorScheme.onSecondaryContainer;
    return Semantics(
      button: true,
      label: text,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Text(
            text,
            style: theme.textTheme.labelMedium?.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Tools sheet ────────────────────────────────────────────────────────────

class _CommunicationToolsSheet {
  static void show(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _ToolsSheetContent(),
    );
  }
}

class _ToolsSheetContent extends StatelessWidget {
  const _ToolsSheetContent();

  static const _tools = [
    _Tool('Keyboard', Icons.keyboard_rounded, RouteNames.keyboardMode,
        Color(0xFF1565C0)),
    _Tool('Feelings', Icons.sentiment_satisfied_rounded, RouteNames.feelings,
        Color(0xFFF9A825)),
    _Tool('My State', Icons.battery_charging_full_rounded,
        RouteNames.neurodiversity, Color(0xFF2E7D32)),
    _Tool('Healthcare', Icons.local_hospital_rounded, RouteNames.healthcare,
        Color(0xFFB71C1C)),
    _Tool('Schedule', Icons.calendar_today_rounded, RouteNames.schedules,
        Color(0xFF6A1B9A)),
    _Tool('Stories', Icons.menu_book_rounded, RouteNames.socialStories,
        Color(0xFF00695C)),
    _Tool('Phrases', Icons.chat_bubble_outline_rounded, RouteNames.quickPhrases,
        Color(0xFF4E342E)),
    _Tool('Analytics', Icons.bar_chart_rounded, RouteNames.analyticsOverview,
        Color(0xFF37474F)),
    _Tool('Education', Icons.school_rounded, RouteNames.education,
        Color(0xFF880E4F)),
    _Tool('Profiles', Icons.switch_account_rounded,
        RouteNames.profileSelection, Color(0xFF283593)),
    _Tool('Caregiver', Icons.supervisor_account_rounded,
        RouteNames.caregiverDashboard, Color(0xFF1B5E20)),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Tools',
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 5,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.8,
            ),
            itemCount: _tools.length,
            itemBuilder: (context, i) => _ToolTile(tool: _tools[i]),
          ),
        ],
      ),
    );
  }
}

class _Tool {
  final String label;
  final IconData icon;
  final String routeName;
  final Color color;
  const _Tool(this.label, this.icon, this.routeName, this.color);
}

class _ToolTile extends StatelessWidget {
  final _Tool tool;
  const _ToolTile({required this.tool});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tool.label,
      child: InkWell(
        onTap: () {
          Navigator.of(context).pop();
          context.pushNamed(tool.routeName);
        },
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 6,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: tool.color.withAlpha(0x1A),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: tool.color.withAlpha(0x40)),
              ),
              child: Icon(tool.icon, color: tool.color, size: 26),
            ),
            Text(
              tool.label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Inline keyboard ────────────────────────────────────────────────────────

class _InlineKeyboard extends ConsumerStatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;

  const _InlineKeyboard({required this.controller, required this.focusNode});

  @override
  ConsumerState<_InlineKeyboard> createState() => _InlineKeyboardState();
}

class _InlineKeyboardState extends ConsumerState<_InlineKeyboard> {
  static const _quickWords = [
    'Yes', 'No', 'Please', 'Thank you', 'Help',
    'More', 'Stop', 'Wait', 'I want', 'I need',
    'I feel', 'Can I', 'Where is', 'I like', 'Not',
    'And', 'But', 'Because', 'My', 'The',
  ];

  Future<void> _speak() async {
    final text = widget.controller.text.trim();
    if (text.isEmpty) return;
    await ref.read(messageBarProvider.notifier).addText(text);
    await TtsService.instance.speak(text);
    PredictionEngine.instance.recordPhrase(
      text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList(),
    );
    widget.controller.clear();
    widget.focusNode.requestFocus();
  }

  void _insertWord(String word) {
    final current = widget.controller.text;
    final needsSpace = current.isNotEmpty && !current.endsWith(' ');
    widget.controller.text = '${needsSpace ? '$current ' : current}$word ';
    widget.controller.selection = TextSelection.fromPosition(
      TextPosition(offset: widget.controller.text.length),
    );
    PredictionEngine.instance.recordWord(word);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          // Text compose area
          Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: theme.colorScheme.outline.withAlpha(0x55)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: widget.controller,
                    focusNode: widget.focusNode,
                    maxLines: 3,
                    minLines: 2,
                    style: theme.textTheme.bodyLarge,
                    decoration: const InputDecoration(
                      hintText: 'Type your message…',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.all(16),
                    ),
                    textCapitalization: TextCapitalization.sentences,
                    onSubmitted: (_) => _speak(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilledButton(
                    onPressed: _speak,
                    style: FilledButton.styleFrom(
                      shape: const CircleBorder(),
                      padding: const EdgeInsets.all(16),
                      backgroundColor: theme.colorScheme.primary,
                    ),
                    child: const Icon(Icons.volume_up_rounded),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Quick word chips
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2.4,
              ),
              itemCount: _quickWords.length,
              itemBuilder: (context, i) => InkWell(
                borderRadius:
                    BorderRadius.circular(AppSpacing.radiusFull),
                onTap: () => _insertWord(_quickWords[i]),
                child: Container(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer,
                    borderRadius:
                        BorderRadius.circular(AppSpacing.radiusFull),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _quickWords[i],
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSecondaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Profile switcher sheet ─────────────────────────────────────────────────

class _ProfileSwitcherSheet extends ConsumerWidget {
  final VoidCallback onSwitched;

  const _ProfileSwitcherSheet({required this.onSwitched});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final profilesAsync = ref.watch(profileListProvider);
    final activeAsync = ref.watch(activeProfileProvider);
    final activeId = activeAsync.valueOrNull?.id;

    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Switch Profile',
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 8),
          profilesAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
              child: Text(
                'Could not load profiles.',
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
            data: (profiles) => ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 200),
              child: ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: profiles.length,
                itemBuilder: (context, i) {
                  final profile = profiles[i];
                  final isActive = profile.id == activeId;
                  return ListTile(
                    leading: CircleAvatar(
                      radius: 20,
                      backgroundColor: theme.colorScheme.primaryContainer,
                      backgroundImage: profile.avatarPath != null
                          ? FileImage(File(profile.avatarPath!))
                          : null,
                      child: profile.avatarPath == null
                          ? Text(
                              profile.name.characters.firstOrNull
                                      ?.toUpperCase() ??
                                  '?',
                              style: TextStyle(
                                color: theme.colorScheme.onPrimaryContainer,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            )
                          : null,
                    ),
                    title: Text(
                      profile.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      profile.type.name[0].toUpperCase() +
                          profile.type.name.substring(1),
                    ),
                    trailing: isActive
                        ? Icon(Icons.check_rounded,
                            color: theme.colorScheme.primary)
                        : Icon(Icons.radio_button_unchecked_rounded,
                            color: theme.colorScheme.outline),
                    onTap: isActive
                        ? () => Navigator.of(context).pop()
                        : () async {
                            await ref
                                .read(activeProfileProvider.notifier)
                                .switchTo(profile.id);
                            onSwitched();
                          },
                  );
                },
              ),
            ),
          ),
          const Divider(height: 1),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.pushNamed(RouteNames.profileSelection);
            },
            child: const Text('Manage Profiles'),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
