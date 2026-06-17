import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/haptics.dart';
import '../../../tts/data/tts_service.dart';

/// Neurodiversity-specific communication tools:
/// energy level, social battery, sensory state, meltdown/shutdown tools.
class NeurodiversityPage extends ConsumerStatefulWidget {
  const NeurodiversityPage({super.key});

  @override
  ConsumerState<NeurodiversityPage> createState() => _NeurodiversityPageState();
}

class _NeurodiversityPageState extends ConsumerState<NeurodiversityPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  int _energyLevel = 5;
  int _socialBattery = 5;
  bool _isMasking = false;
  bool _isShuttingDown = false;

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
        title: const Text('My State'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Energy', icon: Icon(Icons.battery_charging_full_rounded)),
            Tab(text: 'Social', icon: Icon(Icons.people_rounded)),
            Tab(text: 'Crisis', icon: Icon(Icons.warning_amber_rounded)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _EnergyTab(
            energyLevel: _energyLevel,
            isMasking: _isMasking,
            onEnergyChanged: (v) {
              setState(() => _energyLevel = v);
              _speak(_energySpeech(v));
            },
            onMaskingToggle: () {
              setState(() => _isMasking = !_isMasking);
              _speak(_isMasking ? 'I am masking' : 'I am no longer masking');
            },
          ),
          _SocialTab(
            socialBattery: _socialBattery,
            onSocialChanged: (v) {
              setState(() => _socialBattery = v);
              _speak(_socialSpeech(v));
            },
            onSpeak: _speak,
          ),
          _CrisisTab(
            isShuttingDown: _isShuttingDown,
            onShutdownToggle: () {
              setState(() => _isShuttingDown = !_isShuttingDown);
              _speak('I am shutting down. I need quiet and space please.');
            },
            onSpeak: _speak,
          ),
        ],
      ),
    );
  }

  static String _energySpeech(int level) {
    if (level <= 2) return 'I have very low energy. I need to rest.';
    if (level <= 4) return 'I have low energy.';
    if (level <= 6) return 'I have medium energy.';
    if (level <= 8) return 'I have good energy.';
    return 'I have lots of energy!';
  }

  static String _socialSpeech(int level) {
    if (level <= 1) return 'My social battery is empty. I need to be alone.';
    if (level <= 3) return 'My social battery is low. I need a break from people.';
    if (level <= 6) return 'My social battery is okay.';
    if (level <= 8) return 'My social battery is good.';
    return 'I am ready to socialise!';
  }
}

// ── Energy tab ───────────────────────────────────────────────────────────────

class _EnergyTab extends StatelessWidget {
  final int energyLevel;
  final bool isMasking;
  final void Function(int) onEnergyChanged;
  final VoidCallback onMaskingToggle;

  const _EnergyTab({
    required this.energyLevel,
    required this.isMasking,
    required this.onEnergyChanged,
    required this.onMaskingToggle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _energyColor(energyLevel);
    final emoji = _energyEmoji(energyLevel);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          Text(
            'Energy Level',
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),

          Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                emoji,
                key: ValueKey(energyLevel),
                style: const TextStyle(fontSize: 72),
              ),
            ),
          ),

          // Battery bar
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
            child: LinearProgressIndicator(
              value: energyLevel / 10.0,
              minHeight: 24,
              backgroundColor: theme.colorScheme.surfaceContainerHigh,
              color: color,
            ),
          ),

          Text(
            '$energyLevel / 10',
            style: theme.textTheme.headlineMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w900,
            ),
            textAlign: TextAlign.center,
          ),

          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: color,
              thumbColor: color,
              overlayColor: color.withAlpha(0x29),
              trackHeight: 8,
            ),
            child: Slider(
              min: 0,
              max: 10,
              divisions: 10,
              value: energyLevel.toDouble(),
              label: '$energyLevel',
              semanticFormatterCallback: (v) => 'Energy level ${v.round()}',
              onChanged: (v) => onEnergyChanged(v.round()),
            ),
          ),

          const Divider(),

          // Masking indicator
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              isMasking ? Icons.masks_rounded : Icons.face_rounded,
              color: isMasking ? theme.colorScheme.error : theme.colorScheme.primary,
              size: 32,
            ),
            title: Text(
              isMasking ? 'I am masking' : 'I am not masking',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              isMasking
                  ? 'I am hiding how I really feel'
                  : 'I can be myself right now',
            ),
            trailing: Switch(
              value: isMasking,
              onChanged: (_) => onMaskingToggle(),
            ),
          ),

          // Burnout warning
          if (energyLevel <= 2)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              ),
              child: Row(
                spacing: 12,
                children: [
                  Icon(Icons.warning_rounded, color: theme.colorScheme.error),
                  Expanded(
                    child: Text(
                      'Low energy — possible burnout. Rest is important.',
                      style: TextStyle(
                        color: theme.colorScheme.onErrorContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static Color _energyColor(int level) {
    if (level <= 2) return const Color(0xFFB71C1C);
    if (level <= 4) return const Color(0xFFE64A19);
    if (level <= 6) return const Color(0xFFF9A825);
    if (level <= 8) return const Color(0xFF558B2F);
    return const Color(0xFF2E7D32);
  }

  static String _energyEmoji(int level) {
    if (level <= 1) return '😵';
    if (level <= 3) return '😩';
    if (level <= 5) return '😐';
    if (level <= 7) return '🙂';
    if (level <= 9) return '😊';
    return '🤩';
  }
}

// ── Social battery tab ───────────────────────────────────────────────────────

class _SocialTab extends StatelessWidget {
  final int socialBattery;
  final void Function(int) onSocialChanged;
  final void Function(String) onSpeak;

  const _SocialTab({
    required this.socialBattery,
    required this.onSocialChanged,
    required this.onSpeak,
  });

  static const _socialPhrases = [
    ('I need to be alone', Icons.person_off_rounded),
    ('I need a break from talking', Icons.voice_over_off_rounded),
    ('I need quiet time', Icons.volume_off_rounded),
    ('I am ready to talk', Icons.chat_rounded),
    ('I want to spend time with you', Icons.people_rounded),
    ("Let's do something together", Icons.handshake_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = socialBattery <= 3
        ? const Color(0xFFB71C1C)
        : socialBattery <= 6
            ? const Color(0xFFF9A825)
            : const Color(0xFF2E7D32);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          Text(
            'Social Battery',
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),

          Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 120,
                  height: 120,
                  child: CircularProgressIndicator(
                    value: socialBattery / 10.0,
                    strokeWidth: 14,
                    backgroundColor: theme.colorScheme.surfaceContainerHigh,
                    color: color,
                  ),
                ),
                Text(
                  '$socialBattery',
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),

          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: color,
              thumbColor: color,
              overlayColor: color.withAlpha(0x29),
              trackHeight: 8,
            ),
            child: Slider(
              min: 0,
              max: 10,
              divisions: 10,
              value: socialBattery.toDouble(),
              label: '$socialBattery',
              semanticFormatterCallback: (v) => 'Social battery ${v.round()}',
              onChanged: (v) => onSocialChanged(v.round()),
            ),
          ),

          const Divider(),
          Text(
            'Quick phrases',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),

          ..._socialPhrases.map(
            (p) => ListTile(
              leading: Icon(p.$2, color: theme.colorScheme.primary),
              title: Text(p.$1),
              trailing: const Icon(Icons.volume_up_rounded),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
              onTap: () => onSpeak(p.$1),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Crisis tab ───────────────────────────────────────────────────────────────

class _CrisisTab extends StatelessWidget {
  final bool isShuttingDown;
  final VoidCallback onShutdownToggle;
  final void Function(String) onSpeak;

  const _CrisisTab({
    required this.isShuttingDown,
    required this.onShutdownToggle,
    required this.onSpeak,
  });

  static const _crisisPhrases = [
    ('I am having a meltdown', Color(0xFFB71C1C), Icons.whatshot_rounded),
    ('I need to leave now', Color(0xFFE64A19), Icons.exit_to_app_rounded),
    ('Please give me space', Color(0xFF6A1B9A), Icons.social_distance_rounded),
    ('Please do not touch me', Color(0xFF283593), Icons.do_not_touch_rounded),
    ('I need my safe item', Color(0xFF1B5E20), Icons.favorite_rounded),
    ('Please turn down the lights', Color(0xFF37474F), Icons.light_mode_rounded),
    ('Please reduce the noise', Color(0xFF4E342E), Icons.volume_mute_rounded),
    ('I need my caregiver', Color(0xFF1565C0), Icons.person_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.base),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          // Shutdown mode banner
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isShuttingDown
                  ? theme.colorScheme.errorContainer
                  : theme.colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              border: Border.all(
                color: isShuttingDown
                    ? theme.colorScheme.error
                    : theme.colorScheme.outlineVariant,
                width: isShuttingDown ? 2 : 1,
              ),
            ),
            child: Column(
              spacing: 12,
              children: [
                Icon(
                  Icons.power_settings_new_rounded,
                  size: 40,
                  color: isShuttingDown
                      ? theme.colorScheme.error
                      : theme.colorScheme.onSurfaceVariant,
                ),
                Text(
                  isShuttingDown ? 'SHUTDOWN MODE ACTIVE' : 'Shutdown Mode',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: isShuttingDown
                        ? theme.colorScheme.error
                        : theme.colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (isShuttingDown)
                  Text(
                    'I need quiet and space. Please do not pressure me to communicate.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: theme.colorScheme.onErrorContainer),
                  ),
                FilledButton(
                  onPressed: onShutdownToggle,
                  style: FilledButton.styleFrom(
                    backgroundColor: isShuttingDown
                        ? theme.colorScheme.error
                        : theme.colorScheme.primary,
                  ),
                  child: Text(isShuttingDown ? 'Exit Shutdown Mode' : 'Enter Shutdown Mode'),
                ),
              ],
            ),
          ),

          const Divider(),
          Text(
            'Crisis phrases',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),

          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.8,
            ),
            itemCount: _crisisPhrases.length,
            itemBuilder: (context, i) {
              final p = _crisisPhrases[i];
              return Semantics(
                button: true,
                label: p.$1,
                child: GestureDetector(
                  onTap: () => onSpeak(p.$1),
                  child: Container(
                    decoration: BoxDecoration(
                      color: p.$2,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 4,
                      children: [
                        Icon(p.$3, color: Colors.white, size: 24),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            p.$1,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
