import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/haptics.dart';
import '../../../tts/data/tts_service.dart';

// ── Data ─────────────────────────────────────────────────────────────────────

typedef _CoreWord = ({
  String emoji,
  String label,
  Color color,
  String category,
});

const List<_CoreWord> _kCoreWords = [
  (emoji: '🙋', label: 'I', color: Colors.blue, category: 'Pronouns'),
  (emoji: '🖐️', label: 'want', color: Colors.teal, category: 'Verbs'),
  (emoji: '❗', label: 'need', color: Colors.red, category: 'Verbs'),
  (emoji: '💚', label: 'like', color: Colors.green, category: 'Verbs'),
  (emoji: '❌', label: "don't like", color: Colors.orange, category: 'Verbs'),
  (emoji: '🆘', label: 'help', color: Colors.red, category: 'Verbs'),
  (emoji: '➕', label: 'more', color: Colors.teal, category: 'Descriptors'),
  (emoji: '✋', label: 'stop', color: Colors.red, category: 'Verbs'),
  (emoji: '✅', label: 'yes', color: Colors.green, category: 'Social'),
  (emoji: '❎', label: 'no', color: Colors.red, category: 'Social'),
  (emoji: '🙏', label: 'please', color: Colors.purple, category: 'Social'),
  (emoji: '🙏', label: 'thank you', color: Colors.blue, category: 'Social'),
  (emoji: '🚀', label: 'go', color: Colors.teal, category: 'Verbs'),
  (emoji: '👋', label: 'come', color: Colors.blue, category: 'Verbs'),
  (emoji: '👀', label: 'look', color: Colors.purple, category: 'Verbs'),
  (emoji: '👂', label: 'listen', color: Colors.orange, category: 'Verbs'),
  (emoji: '⏳', label: 'wait', color: Colors.orange, category: 'Verbs'),
  (emoji: '✅', label: 'all done', color: Colors.green, category: 'Descriptors'),
  (emoji: '🍽️', label: 'eat', color: Colors.orange, category: 'Verbs'),
  (emoji: '💧', label: 'drink', color: Colors.blue, category: 'Verbs'),
  (emoji: '😴', label: 'sleep', color: Colors.indigo, category: 'Verbs'),
  (emoji: '🚽', label: 'toilet', color: Colors.teal, category: 'Verbs'),
  (emoji: '🏠', label: 'home', color: Colors.blue, category: 'Verbs'),
  (emoji: '🏫', label: 'school', color: Colors.orange, category: 'Verbs'),
];

const Map<String, List<String>> _kCategoryWords = {
  'Pronouns': ['I', 'you', 'we', 'he', 'she', 'they'],
  'Verbs': ['want', 'need', 'like', 'go', 'come', 'help', 'stop', 'wait', 'make', 'do', 'have', 'get'],
  'Descriptors': ['more', 'all done', 'big', 'little', 'fast', 'slow', 'different', 'same'],
  'Social': ['please', 'thank you', 'yes', 'no', 'help', 'sorry', 'hi', 'bye'],
};

const Map<String, Color> _kCategoryColors = {
  'Pronouns': Colors.blue,
  'Verbs': Colors.teal,
  'Descriptors': Colors.orange,
  'Social': Colors.purple,
};

// ── Page ─────────────────────────────────────────────────────────────────────

class EducationPage extends ConsumerStatefulWidget {
  const EducationPage({super.key});

  @override
  ConsumerState<EducationPage> createState() => _EducationPageState();
}

class _EducationPageState extends ConsumerState<EducationPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  int _knownCount = 0;

  void _onKnown() => setState(() => _knownCount++);
  void _resetSession() => setState(() => _knownCount = 0);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Education'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.base),
            child: Center(
              child: Text(
                '$_knownCount / ${_kCoreWords.length}',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.style_rounded), text: 'Flashcards'),
            Tab(icon: Icon(Icons.grid_view_rounded), text: 'Core Words'),
            Tab(icon: Icon(Icons.bar_chart_rounded), text: 'Progress'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _FlashcardsTab(onKnown: _onKnown),
          const _CoreWordsTab(),
          _ProgressTab(
            knownCount: _knownCount,
            total: _kCoreWords.length,
            onReset: _resetSession,
          ),
        ],
      ),
    );
  }
}

// ── Tab 1: Flashcards ────────────────────────────────────────────────────────

class _FlashcardsTab extends StatefulWidget {
  final VoidCallback onKnown;

  const _FlashcardsTab({required this.onKnown});

  @override
  State<_FlashcardsTab> createState() => _FlashcardsTabState();
}

class _FlashcardsTabState extends State<_FlashcardsTab> {
  late List<_CoreWord> _deck;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _deck = List.of(_kCoreWords)..shuffle(Random());
  }

  _CoreWord get _current => _deck[_index];

  void _next() {
    setState(() {
      _index = (_index + 1) % _deck.length;
    });
  }

  void _knew() {
    widget.onKnown();
    AltHaptics.success();
    _next();
  }

  void _stillLearning() {
    AltHaptics.light();
    _next();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.base),
          child: Text(
            '${_index + 1} / ${_deck.length}',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: _FlashCard(
                key: ValueKey('${_current.label}_$_index'),
                word: _current,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.base,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Row(
            spacing: AppSpacing.base,
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _stillLearning,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Still learning'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.base),
                  ),
                ),
              ),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _knew,
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('I knew it'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.base),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
          child: OutlinedButton.icon(
            onPressed: _next,
            icon: const Icon(Icons.arrow_forward_rounded),
            label: const Text('Next card'),
          ),
        ),
      ],
    );
  }
}

// ── Flashcard widget ─────────────────────────────────────────────────────────

class _FlashCard extends StatefulWidget {
  final _CoreWord word;
  const _FlashCard({super.key, required this.word});

  @override
  State<_FlashCard> createState() => _FlashCardState();
}

class _FlashCardState extends State<_FlashCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flipController;
  late final Animation<double> _flipAnimation;
  bool _showBack = false;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _flipAnimation = Tween<double>(begin: 0, end: pi).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _flipController.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (_flipController.isAnimating) return;
    if (_showBack) {
      _flipController.reverse();
    } else {
      _flipController.forward();
      TtsService.instance.speak(widget.word.label);
      AltHaptics.medium();
    }
    setState(() => _showBack = !_showBack);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = widget.word.color;

    return GestureDetector(
      onTap: _handleTap,
      child: AnimatedBuilder(
        animation: _flipAnimation,
        builder: (context, child) {
          final angle = _flipAnimation.value;
          final isFrontVisible = angle < pi / 2;

          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(angle),
            child: isFrontVisible
                ? _CardFace(
                    color: color,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: AppSpacing.base,
                      children: [
                        Text(
                          widget.word.emoji,
                          style: const TextStyle(fontSize: 96),
                        ),
                        Text(
                          'Tap to reveal',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.white.withAlpha(0xCC),
                          ),
                        ),
                      ],
                    ),
                  )
                : Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(pi),
                    child: _CardFace(
                      color: color,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: AppSpacing.base,
                        children: [
                          Text(
                            widget.word.emoji,
                            style: const TextStyle(fontSize: 72),
                          ),
                          Text(
                            widget.word.label,
                            style: theme.textTheme.displaySmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.base,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withAlpha(0x33),
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.radiusFull),
                            ),
                            child: Text(
                              widget.word.category,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          );
        },
      ),
    );
  }
}

class _CardFace extends StatelessWidget {
  final Color color;
  final Widget child;

  const _CardFace({required this.color, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 340,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, color.withAlpha(0xCC)],
        ),
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        boxShadow: [
          BoxShadow(
            color: color.withAlpha(0x66),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

// ── Tab 2: Core Words ────────────────────────────────────────────────────────

class _CoreWordsTab extends StatelessWidget {
  const _CoreWordsTab();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.base),
      itemCount: _kCategoryWords.length,
      itemBuilder: (context, i) {
        final category = _kCategoryWords.keys.elementAt(i);
        final words = _kCategoryWords[category]!;
        final color = _kCategoryColors[category] ?? Colors.grey;

        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.base,
            children: [
              Row(
                spacing: AppSpacing.sm,
                children: [
                  Container(
                    width: 4,
                    height: 20,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                    ),
                  ),
                  Text(
                    category,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: words
                    .map((word) => _CoreWordChip(word: word, color: color))
                    .toList(),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CoreWordChip extends StatelessWidget {
  final String word;
  final Color color;

  const _CoreWordChip({required this.word, required this.color});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: color.withAlpha(0x1A),
      borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
        onTap: () {
          TtsService.instance.speak(word);
          AltHaptics.medium();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.base,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
            border: Border.all(color: color.withAlpha(0x66)),
          ),
          child: Text(
            word,
            style: theme.textTheme.labelLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Tab 3: Progress ──────────────────────────────────────────────────────────

class _ProgressTab extends StatelessWidget {
  final int knownCount;
  final int total;
  final VoidCallback onReset;

  const _ProgressTab({
    required this.knownCount,
    required this.total,
    required this.onReset,
  });

  String get _motivationalMessage {
    if (total == 0) return 'Just getting started!';
    final fraction = knownCount / total;
    if (fraction == 0) return 'Just getting started!';
    if (fraction <= 0.4) return 'Keep practising!';
    if (fraction <= 0.7) return 'Great progress!';
    return 'Amazing work!';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fraction = total == 0 ? 0.0 : knownCount / total;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.base),
      children: [
        const SizedBox(height: AppSpacing.base),
        _ScoreCard(
          knownCount: knownCount,
          total: total,
          fraction: fraction,
          message: _motivationalMessage,
        ),
        const SizedBox(height: AppSpacing.xl),
        Center(
          child: OutlinedButton.icon(
            onPressed: onReset,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Reset session'),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          spacing: AppSpacing.sm,
          children: [
            Icon(Icons.lightbulb_rounded,
                size: 20, color: theme.colorScheme.primary),
            Text(
              'Did you know?',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.base),
        const _TipCard(
          tip: 'Model AAC use alongside the learner. Use the device yourself to show how it works — this builds understanding and reduces stigma.',
        ),
        const SizedBox(height: AppSpacing.sm),
        const _TipCard(
          tip: 'Celebrate all communication attempts. Whether it\'s a gesture, a look, or a symbol tap, every attempt at communication is a success.',
        ),
        const SizedBox(height: AppSpacing.sm),
        const _TipCard(
          tip: 'Build vocabulary around the learner\'s interests. Personalised words are learned faster and used more often than generic core vocabulary alone.',
        ),
      ],
    );
  }
}

class _ScoreCard extends StatelessWidget {
  final int knownCount;
  final int total;
  final double fraction;
  final String message;

  const _ScoreCard({
    required this.knownCount,
    required this.total,
    required this.fraction,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.primary;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: color.withAlpha(0x1A),
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: color.withAlpha(0x33)),
      ),
      child: Column(
        spacing: AppSpacing.base,
        children: [
          Text(
            '$knownCount',
            style: theme.textTheme.displayLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            'flashcards learned this session',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 12,
              backgroundColor: theme.colorScheme.surfaceContainerHigh,
              color: color,
            ),
          ),
          Text(
            '${(fraction * 100).round()}% of $total words',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(
            message,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: color,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  final String tip;
  const _TipCard({required this.tip});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.base),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.base,
        children: [
          Icon(
            Icons.tips_and_updates_rounded,
            size: 20,
            color: Colors.amber.shade700,
          ),
          Expanded(
            child: Text(tip, style: theme.textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
