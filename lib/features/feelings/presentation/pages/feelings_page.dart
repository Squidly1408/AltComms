import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/haptics.dart';
import '../../../tts/data/tts_service.dart';

/// Emotion communication board — accessible grid of feelings, pain scale,
/// and sensory intensity. Designed for quick, one-tap emotional expression.
class FeelingsPage extends ConsumerStatefulWidget {
  const FeelingsPage({super.key});

  @override
  ConsumerState<FeelingsPage> createState() => _FeelingsPageState();
}

class _FeelingsPageState extends ConsumerState<FeelingsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  int _painLevel = 0;
  int _intensityLevel = 3;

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

  Future<void> _speak(String text) async {
    await AltHaptics.medium();
    await TtsService.instance.speak(text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('How I Feel'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Emotions', icon: Icon(Icons.sentiment_satisfied_rounded)),
            Tab(text: 'Pain', icon: Icon(Icons.healing_rounded)),
            Tab(text: 'Sensory', icon: Icon(Icons.sensors_rounded)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _EmotionGrid(onEmotionTap: _speak),
          _PainScale(
            level: _painLevel,
            onChanged: (v) {
              setState(() => _painLevel = v);
              _speak(_painDescription(v));
            },
          ),
          _SensoryMeter(
            intensity: _intensityLevel,
            onChanged: (v) {
              setState(() => _intensityLevel = v);
              _speak(_sensoryDescription(v));
            },
          ),
        ],
      ),
    );
  }

  static String _painDescription(int level) {
    if (level == 0) return 'I have no pain';
    if (level <= 2) return 'I have a little pain. Pain level $level out of 10.';
    if (level <= 4) return 'I have mild pain. Pain level $level out of 10.';
    if (level <= 6) return 'I have moderate pain. Pain level $level out of 10.';
    if (level <= 8) return 'I have severe pain. Pain level $level out of 10.';
    return 'I have very severe pain. Pain level $level out of 10. I need help.';
  }

  static String _sensoryDescription(int level) {
    const labels = [
      'I feel calm',
      'I feel mostly calm',
      'I am starting to feel overwhelmed',
      'I feel overwhelmed',
      'I need a sensory break now',
    ];
    return labels[level.clamp(0, labels.length - 1)];
  }
}

// ── Emotion grid ────────────────────────────────────────────────────────────

class _EmotionGrid extends StatelessWidget {
  final void Function(String) onEmotionTap;
  const _EmotionGrid({required this.onEmotionTap});

  static const _emotions = [
    _Emotion('Happy', '😊', Color(0xFFF9A825), 'I feel happy'),
    _Emotion('Excited', '🤩', Color(0xFFFF6F00), 'I feel excited'),
    _Emotion('Calm', '😌', Color(0xFF1B5E20), 'I feel calm'),
    _Emotion('Sad', '😢', Color(0xFF1565C0), 'I feel sad'),
    _Emotion('Angry', '😠', Color(0xFFB71C1C), 'I feel angry'),
    _Emotion('Scared', '😨', Color(0xFF6A1B9A), 'I feel scared'),
    _Emotion('Tired', '😴', Color(0xFF37474F), 'I feel tired'),
    _Emotion('Confused', '😕', Color(0xFF4E342E), 'I feel confused'),
    _Emotion('Frustrated', '😤', Color(0xFFE64A19), 'I feel frustrated'),
    _Emotion('Anxious', '😰', Color(0xFF283593), 'I feel anxious'),
    _Emotion('Bored', '😑', Color(0xFF546E7A), 'I feel bored'),
    _Emotion('Proud', '😎', Color(0xFF2E7D32), 'I feel proud'),
    _Emotion('Loved', '🥰', Color(0xFFAD1457), 'I feel loved'),
    _Emotion('Lonely', '🥺', Color(0xFF00695C), 'I feel lonely'),
    _Emotion('Silly', '🤪', Color(0xFF6A1B9A), 'I feel silly'),
    _Emotion('Grateful', '🙏', Color(0xFF558B2F), 'I feel grateful'),
  ];

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(AppSpacing.base),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
      ),
      itemCount: _emotions.length,
      itemBuilder: (context, i) => _EmotionButton(
        emotion: _emotions[i],
        onTap: () => onEmotionTap(_emotions[i].speech),
      ),
    );
  }
}

class _Emotion {
  final String label;
  final String emoji;
  final Color color;
  final String speech;
  const _Emotion(this.label, this.emoji, this.color, this.speech);
}

class _EmotionButton extends StatefulWidget {
  final _Emotion emotion;
  final VoidCallback onTap;
  const _EmotionButton({required this.emotion, required this.onTap});

  @override
  State<_EmotionButton> createState() => _EmotionButtonState();
}

class _EmotionButtonState extends State<_EmotionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.emotion.label,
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
              color: widget.emotion.color,
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              border: Border.all(
                color: Colors.white.withAlpha(0x33),
                width: 1.5,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 4,
              children: [
                Text(
                  widget.emotion.emoji,
                  style: const TextStyle(fontSize: 28),
                ),
                Text(
                  widget.emotion.label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Pain scale ───────────────────────────────────────────────────────────────

class _PainScale extends StatelessWidget {
  final int level;
  final void Function(int) onChanged;

  const _PainScale({required this.level, required this.onChanged});

  static const _faces = ['😊', '🙂', '😐', '🙁', '😣', '😖', '😩', '😭', '🤯', '😵', '💀'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _colorForLevel(level);

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 24,
        children: [
          Text(
            'Pain Scale',
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),

          // Large face display
          Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                _faces[level],
                key: ValueKey(level),
                style: const TextStyle(fontSize: 80),
              ),
            ),
          ),

          // Level indicator
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
              ),
              child: Text(
                level == 0 ? 'No pain' : 'Pain level: $level / 10',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
            ),
          ),

          // Slider
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: color,
              thumbColor: color,
              overlayColor: color.withAlpha(0x29),
              trackHeight: 12,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 16),
            ),
            child: Slider(
              min: 0,
              max: 10,
              divisions: 10,
              value: level.toDouble(),
              label: '$level',
              semanticFormatterCallback: (v) => 'Pain level ${v.round()}',
              onChanged: (v) => onChanged(v.round()),
            ),
          ),

          // Quick-tap row (0, 2, 4, 6, 8, 10)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [0, 2, 4, 6, 8, 10].map((n) {
              final selected = level == n;
              return Semantics(
                button: true,
                label: 'Pain level $n',
                selected: selected,
                child: GestureDetector(
                  onTap: () => onChanged(n),
                  child: CircleAvatar(
                    radius: 22,
                    backgroundColor: selected ? color : theme.colorScheme.surfaceContainerHigh,
                    child: Text(
                      '$n',
                      style: TextStyle(
                        color: selected ? Colors.white : theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  static Color _colorForLevel(int level) {
    if (level == 0) return const Color(0xFF2E7D32);
    if (level <= 3) return const Color(0xFFF9A825);
    if (level <= 6) return const Color(0xFFE64A19);
    return const Color(0xFFB71C1C);
  }
}

// ── Sensory meter ────────────────────────────────────────────────────────────

class _SensoryMeter extends StatelessWidget {
  final int intensity;
  final void Function(int) onChanged;

  const _SensoryMeter({required this.intensity, required this.onChanged});

  static const _labels = [
    'Calm', 'Mostly calm', 'Getting overwhelmed',
    'Overwhelmed', 'Need a break NOW',
  ];

  static const _colors = [
    Color(0xFF2E7D32), Color(0xFF558B2F), Color(0xFFF9A825),
    Color(0xFFE64A19), Color(0xFFB71C1C),
  ];

  static const _icons = [
    Icons.sentiment_very_satisfied_rounded,
    Icons.sentiment_satisfied_rounded,
    Icons.sentiment_neutral_rounded,
    Icons.sentiment_dissatisfied_rounded,
    Icons.sentiment_very_dissatisfied_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _colors[intensity];

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          Text(
            'Sensory Level',
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),

          // Big indicator
          Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: color.withAlpha(0x1A),
                shape: BoxShape.circle,
                border: Border.all(color: color, width: 4),
              ),
              child: Icon(_icons[intensity], size: 64, color: color),
            ),
          ),

          Center(
            child: Text(
              _labels[intensity],
              style: theme.textTheme.titleLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
              ),
              textAlign: TextAlign.center,
            ),
          ),

          // 5-button row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(5, (i) {
              final selected = intensity == i;
              return Semantics(
                button: true,
                label: _labels[i],
                selected: selected,
                child: GestureDetector(
                  onTap: () => onChanged(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: selected ? _colors[i] : theme.colorScheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? _colors[i] : theme.colorScheme.outline,
                        width: selected ? 3 : 1,
                      ),
                    ),
                    child: Icon(
                      _icons[i],
                      color: selected ? Colors.white : _colors[i],
                      size: 28,
                    ),
                  ),
                ),
              );
            }),
          ),

          // Sensory categories
          const Divider(),
          Text(
            'What is overwhelming?',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              'Noise', 'Lights', 'Touch', 'Smell', 'Crowds',
              'Temperature', 'Movement', 'Texture', 'Change',
            ].map((s) => _SensoryChip(label: s)).toList(),
          ),
        ],
      ),
    );
  }
}

class _SensoryChip extends StatefulWidget {
  final String label;
  const _SensoryChip({required this.label});

  @override
  State<_SensoryChip> createState() => _SensoryChipState();
}

class _SensoryChipState extends State<_SensoryChip> {
  bool _active = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: widget.label,
      selected: _active,
      child: GestureDetector(
        onTap: () {
          setState(() => _active = !_active);
          if (_active) TtsService.instance.speak('${widget.label} is overwhelming me');
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: _active ? theme.colorScheme.errorContainer : theme.colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
            border: Border.all(
              color: _active ? theme.colorScheme.error : theme.colorScheme.outline,
            ),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              color: _active ? theme.colorScheme.onErrorContainer : theme.colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
