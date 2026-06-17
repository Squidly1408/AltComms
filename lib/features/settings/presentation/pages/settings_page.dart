import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/route_names.dart';
import '../providers/settings_provider.dart';
import '../../../tts/presentation/providers/tts_provider.dart';
import '../../../communication/presentation/providers/communication_provider.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          _SettingsCard(
            header: 'Communication',
            children: [_CommunicationSettings()],
          ),
          _SettingsCard(
            header: 'Display & Appearance',
            children: [_DisplaySettings()],
          ),
          _SettingsCard(
            header: 'Accessibility',
            children: [_AccessibilitySettings()],
          ),
          _SettingsCard(
            header: 'Voice & Speech',
            children: [_VoiceSettingsTile()],
          ),
          _SettingsCard(
            header: 'Wellbeing & Health',
            children: [_WellbeingTiles()],
          ),
          _SettingsCard(
            header: 'Tools',
            children: [_ToolsTiles()],
          ),
          _SettingsCard(
            header: 'Profiles',
            children: [_ProfilesTile()],
          ),
          _SettingsCard(
            header: 'Data & Security',
            children: [_DataSettings()],
          ),
          _SettingsCard(
            header: 'About',
            children: [_AboutTile()],
          ),
        ],
      ),
    );
  }
}

// ── Settings card ──────────────────────────────────────────────────────────

class _SettingsCard extends StatelessWidget {
  final String header;
  final List<Widget> children;

  const _SettingsCard({required this.header, required this.children});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
            child: Text(
              header.toUpperCase(),
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4,
              ),
            ),
          ),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: theme.colorScheme.outlineVariant.withAlpha(0xAA),
              ),
            ),
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}

// ── Communication settings ─────────────────────────────────────────────────

class _CommunicationSettings extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final autoSpeak = ref.watch(autoSpeakSettingProvider);
    final haptics = ref.watch(hapticsSettingProvider);

    return Column(
      children: [
        SwitchListTile(
          secondary: const Icon(Icons.volume_up_rounded),
          title: const Text('Auto-speak on tap'),
          subtitle: const Text(
              'Speak each symbol immediately when tapped'),
          value: autoSpeak,
          onChanged: (v) async {
            await ref.read(autoSpeakSettingProvider.notifier).set(v);
            ref.read(autoSpeakProvider.notifier).state = v;
          },
        ),
        const Divider(height: 1, indent: 16, endIndent: 16),
        SwitchListTile(
          secondary: const Icon(Icons.vibration_rounded),
          title: const Text('Haptic feedback'),
          subtitle: const Text('Vibrate on symbol tap'),
          value: haptics,
          onChanged: (v) async {
            await ref.read(hapticsSettingProvider.notifier).set(v);
            ref.read(hapticsEnabledProvider.notifier).state = v;
          },
        ),
      ],
    );
  }
}

// ── Display settings ───────────────────────────────────────────────────────

class _DisplaySettings extends ConsumerWidget {
  static const _themes = [
    (0, Icons.brightness_auto_rounded, 'System default'),
    (1, Icons.light_mode_rounded, 'Light'),
    (2, Icons.dark_mode_rounded, 'Dark'),
    (3, Icons.contrast_rounded, 'High Contrast'),
    (4, Icons.spa_rounded, 'Calm'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeIdx = ref.watch(themeModeIndexProvider);
    final fontScale = ref.watch(fontScaleProvider);
    final dyslexia = ref.watch(dyslexiaFontProvider);
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Theme picker
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text('Theme',
              style: theme.textTheme.titleSmall
                  ?.copyWith(color: theme.colorScheme.onSurface)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _themes.map((t) {
              final isSelected = themeIdx == t.$1;
              return Semantics(
                selected: isSelected,
                button: true,
                label: t.$3,
                child: FilterChip(
                  avatar: Icon(t.$2, size: 16),
                  label: Text(t.$3),
                  selected: isSelected,
                  onSelected: (_) =>
                      ref.read(themeModeIndexProvider.notifier).set(t.$1),
                ),
              );
            }).toList(),
          ),
        ),

        const Divider(indent: 16, endIndent: 16),

        // Font scale
        ListTile(
          leading: const Icon(Icons.text_fields_rounded),
          title: const Text('Text Size'),
          subtitle: Slider(
            value: fontScale,
            min: 0.8,
            max: 2.0,
            divisions: 12,
            label: '${(fontScale * 100).round()}%',
            onChanged: (v) =>
                ref.read(fontScaleProvider.notifier).set(v),
          ),
          trailing: Text(
            '${(fontScale * 100).round()}%',
            style: theme.textTheme.labelMedium,
          ),
        ),

        const Divider(indent: 16, endIndent: 16),

        // Dyslexia font
        SwitchListTile(
          secondary: const Icon(Icons.font_download_rounded),
          title: const Text('Dyslexia-friendly font'),
          subtitle: const Text('OpenDyslexic — add fonts to assets/fonts/ to enable'),
          value: dyslexia,
          onChanged: (v) =>
              ref.read(dyslexiaFontProvider.notifier).state = v,
        ),
      ],
    );
  }
}

// ── Accessibility settings ─────────────────────────────────────────────────

class _AccessibilitySettings extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reducedMotion = ref.watch(reducedMotionProvider);

    return Column(
      children: [
        SwitchListTile(
          secondary: const Icon(Icons.animation_rounded),
          title: const Text('Reduce motion'),
          subtitle: const Text('Disable animations and transitions'),
          value: reducedMotion,
          onChanged: (v) =>
              ref.read(reducedMotionProvider.notifier).set(v),
        ),
        const Divider(height: 1, indent: 16, endIndent: 16),
        ListTile(
          leading: const Icon(Icons.accessibility_new_rounded),
          title: const Text('Accessibility settings'),
          subtitle: const Text('Switch scanning, dwell, input method'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () =>
              context.pushNamed(RouteNames.settingsAccessibility),
        ),
      ],
    );
  }
}

// ── Wellbeing tiles ────────────────────────────────────────────────────────

class _WellbeingTiles extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.sentiment_satisfied_rounded),
          title: const Text('Feelings & Emotions'),
          subtitle: const Text('Emotion boards, pain scale, sensory meter'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.pushNamed(RouteNames.feelings),
        ),
        const Divider(height: 1, indent: 16, endIndent: 16),
        ListTile(
          leading: const Icon(Icons.battery_charging_full_rounded),
          title: const Text('My State'),
          subtitle: const Text('Energy, social battery, meltdown tools'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.pushNamed(RouteNames.neurodiversity),
        ),
        const Divider(height: 1, indent: 16, endIndent: 16),
        ListTile(
          leading: const Icon(Icons.local_hospital_rounded),
          title: const Text('Healthcare'),
          subtitle: const Text('Symptoms, doctor, hospital, emergency'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.pushNamed(RouteNames.healthcare),
        ),
        const Divider(height: 1, indent: 16, endIndent: 16),
        ListTile(
          leading: const Icon(Icons.warning_rounded),
          title: const Text('Emergency'),
          subtitle: const Text('One-tap emergency communication'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.pushNamed(RouteNames.emergency),
        ),
      ],
    );
  }
}

// ── Tools tiles ────────────────────────────────────────────────────────────

class _ToolsTiles extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.chat_bubble_outline_rounded),
          title: const Text('Quick Phrases'),
          subtitle: const Text('Manage your saved phrases'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.pushNamed(RouteNames.quickPhrases),
        ),
        const Divider(height: 1, indent: 16, endIndent: 16),
        ListTile(
          leading: const Icon(Icons.calendar_today_rounded),
          title: const Text('Visual Schedules'),
          subtitle: const Text('Daily routines and timetables'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.pushNamed(RouteNames.schedules),
        ),
        const Divider(height: 1, indent: 16, endIndent: 16),
        ListTile(
          leading: const Icon(Icons.menu_book_rounded),
          title: const Text('Social Stories'),
          subtitle: const Text('Prepare for new situations'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.pushNamed(RouteNames.socialStories),
        ),
        const Divider(height: 1, indent: 16, endIndent: 16),
        ListTile(
          leading: const Icon(Icons.school_rounded),
          title: const Text('Education'),
          subtitle: const Text('Vocabulary flashcards and core word practice'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.pushNamed(RouteNames.education),
        ),
        const Divider(height: 1, indent: 16, endIndent: 16),
        ListTile(
          leading: const Icon(Icons.bar_chart_rounded),
          title: const Text('Analytics'),
          subtitle: const Text('Usage stats and vocabulary growth'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.pushNamed(RouteNames.analyticsOverview),
        ),
        const Divider(height: 1, indent: 16, endIndent: 16),
        ListTile(
          leading: const Icon(Icons.family_restroom_rounded),
          title: const Text('Caregiver Dashboard'),
          subtitle: const Text('Goals, reports, vocabulary tracking'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.pushNamed(RouteNames.caregiverDashboard),
        ),
      ],
    );
  }
}

// ── Voice settings tile ────────────────────────────────────────────────────

class _VoiceSettingsTile extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final voice = ref.watch(voiceSettingsProvider);

    return ListTile(
      leading: const Icon(Icons.record_voice_over_rounded),
      title: const Text('Voice & Speech'),
      subtitle: Text(
        voice.voiceName != null
            ? '${voice.voiceName} · ${(voice.speechRate * 100).round()}%'
            : 'Default voice',
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => context.pushNamed(RouteNames.settingsVoice),
    );
  }
}

// ── Profiles tile ──────────────────────────────────────────────────────────

class _ProfilesTile extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.manage_accounts_rounded),
      title: const Text('Manage Profiles'),
      subtitle: const Text('Create, edit, or switch profiles'),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => context.pushNamed(RouteNames.profileSelection),
    );
  }
}

// ── Data settings ──────────────────────────────────────────────────────────

class _DataSettings extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.backup_rounded),
          title: const Text('Backup & Restore'),
          subtitle: const Text('Export or import your data'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.pushNamed(RouteNames.settingsBackup),
        ),
        const Divider(height: 1, indent: 16, endIndent: 16),
        ListTile(
          leading: const Icon(Icons.lock_rounded),
          title: const Text('Security'),
          subtitle: const Text('PIN lock, biometric access'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.pushNamed(RouteNames.settingsSecurity),
        ),
      ],
    );
  }
}

// ── About tile ─────────────────────────────────────────────────────────────

class _AboutTile extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.info_outline_rounded),
      title: const Text('About AltComms'),
      subtitle: Text('Version $kAppVersion'),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => context.pushNamed(RouteNames.settingsAbout),
    );
  }
}
