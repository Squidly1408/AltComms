import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../providers/tts_provider.dart';
import '../../domain/entities/voice_settings.dart';
import '../../../../shared/presentation/widgets/loading_indicator.dart';

class VoiceSettingsPage extends ConsumerWidget {
  const VoiceSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(voiceSettingsProvider);
    final tts = ref.read(ttsServiceProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Voice & Speech'),
        actions: [
          TextButton(
            onPressed: () => tts.speak('Hello, I am communicating with AltComms.'),
            child: const Text('Test'),
          ),
        ],
      ),
      body: ListView(
        padding: AppInsets.page,
        children: [
          // ── Voice selection ──────────────────────────────────────────
          _SectionTitle('Voice'),
          const SizedBox(height: 8),
          _VoiceSelector(current: settings),
          const SizedBox(height: AppSpacing.xl),

          // ── Speech Rate ──────────────────────────────────────────────
          _SectionTitle('Speech Rate'),
          _RateSlider(value: settings.speechRate),
          const SizedBox(height: AppSpacing.xl),

          // ── Pitch ────────────────────────────────────────────────────
          _SectionTitle('Pitch'),
          _PitchSlider(value: settings.pitch),
          const SizedBox(height: AppSpacing.xl),

          // ── Volume ───────────────────────────────────────────────────
          _SectionTitle('Volume'),
          _VolumeSlider(value: settings.volume),
          const SizedBox(height: AppSpacing.xl),

          // ── Language ─────────────────────────────────────────────────
          _SectionTitle('Language'),
          _LanguagePicker(current: settings.language),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.primary,
            ),
      );
}

class _VoiceSelector extends ConsumerWidget {
  final VoiceSettings current;
  const _VoiceSelector({required this.current});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final voicesAsync = ref.watch(availableVoicesProvider);

    return voicesAsync.when(
      loading: () => const AltLoadingIndicator(message: 'Loading voices…'),
      error: (_, _) => const Text('Could not load voices'),
      data: (voices) {
        if (voices.isEmpty) {
          return const Text(
              'No voices found. Install TTS voices in your device settings.');
        }

        return DropdownButtonFormField<String>(
          initialValue: current.voiceId,
          decoration: const InputDecoration(
            labelText: 'Voice',
            prefixIcon: Icon(Icons.record_voice_over_rounded),
          ),
          items: voices
              .map((v) => DropdownMenuItem(
                    value: v.name,
                    child: Text(
                      '${v.name} (${v.locale})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ))
              .toList(),
          onChanged: (name) {
            if (name == null) return;
            final voice = voices.firstWhere((v) => v.name == name);
            ref.read(voiceSettingsProvider.notifier).setVoice(voice);
          },
        );
      },
    );
  }
}

class _RateSlider extends ConsumerWidget {
  final double value;
  const _RateSlider({required this.value});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.slow_motion_video_rounded, size: 20),
            Expanded(
              child: Slider(
                value: value,
                min: 0.1,
                max: 1.0,
                divisions: 18,
                label: _rateLabel(value),
                onChanged: (v) =>
                    ref.read(voiceSettingsProvider.notifier).setRate(v),
              ),
            ),
            const Icon(Icons.fast_forward_rounded, size: 20),
          ],
        ),
        Center(
          child: Text(
            _rateLabel(value),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }

  String _rateLabel(double v) {
    if (v < 0.25) return 'Very Slow';
    if (v < 0.4) return 'Slow';
    if (v < 0.6) return 'Normal';
    if (v < 0.75) return 'Fast';
    return 'Very Fast';
  }
}

class _PitchSlider extends ConsumerWidget {
  final double value;
  const _PitchSlider({required this.value});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        const Icon(Icons.arrow_downward_rounded, size: 20),
        Expanded(
          child: Slider(
            value: value,
            min: 0.5,
            max: 2.0,
            divisions: 15,
            label: '${(value * 100).round()}%',
            onChanged: (v) =>
                ref.read(voiceSettingsProvider.notifier).setPitch(v),
          ),
        ),
        const Icon(Icons.arrow_upward_rounded, size: 20),
      ],
    );
  }
}

class _VolumeSlider extends ConsumerWidget {
  final double value;
  const _VolumeSlider({required this.value});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        const Icon(Icons.volume_mute_rounded, size: 20),
        Expanded(
          child: Slider(
            value: value,
            min: 0.0,
            max: 1.0,
            divisions: 10,
            label: '${(value * 100).round()}%',
            onChanged: (v) =>
                ref.read(voiceSettingsProvider.notifier).setVolume(v),
          ),
        ),
        const Icon(Icons.volume_up_rounded, size: 20),
      ],
    );
  }
}

class _LanguagePicker extends ConsumerWidget {
  final String current;
  const _LanguagePicker({required this.current});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final langsAsync = ref.watch(availableLanguagesProvider);

    return langsAsync.when(
      loading: () => const AltLoadingIndicator(),
      error: (_, _) => const Text('Could not load languages'),
      data: (langs) => DropdownButtonFormField<String>(
        initialValue: langs.contains(current) ? current : null,
        decoration: const InputDecoration(
          labelText: 'Language',
          prefixIcon: Icon(Icons.language_rounded),
        ),
        items: langs
            .map((l) => DropdownMenuItem(value: l, child: Text(l)))
            .toList(),
        onChanged: (l) {
          if (l != null) {
            ref.read(voiceSettingsProvider.notifier).setLanguage(l);
          }
        },
      ),
    );
  }
}
