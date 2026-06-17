import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../features/tts/data/tts_service.dart';
import '../../../../core/utils/haptics.dart';

/// Full-screen emergency communication overlay.
///
/// High-contrast, large-target, one-tap phrases. Accessible with a single
/// switch or eye-gaze. No navigation depth — everything is one tap away.
class EmergencyPage extends ConsumerStatefulWidget {
  const EmergencyPage({super.key});

  @override
  ConsumerState<EmergencyPage> createState() => _EmergencyPageState();
}

class _EmergencyPageState extends ConsumerState<EmergencyPage>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _speak(String phrase) async {
    await AltHaptics.heavy();
    await TtsService.instance.speak(phrase);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            _Header(onClose: () => Navigator.of(context).pop()),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: _PhraseGrid(onPhraseTap: _speak),
              ),
            ),
            _CallButton(pulseAnimation: _pulseAnimation),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

// ── Header ─────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  final VoidCallback onClose;
  const _Header({required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.red.shade900,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.emergency_rounded, color: Colors.white, size: 28),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'EMERGENCY COMMUNICATION',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'Close emergency screen',
            child: IconButton(
              icon: const Icon(Icons.close_rounded, color: Colors.white),
              iconSize: 32,
              tooltip: 'Close',
              onPressed: onClose,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Phrase grid ─────────────────────────────────────────────────────────────

class _PhraseGrid extends StatelessWidget {
  final void Function(String) onPhraseTap;
  const _PhraseGrid({required this.onPhraseTap});

  static const _phrases = [
    _EmergencyPhrase(
      text: 'I need help',
      icon: Icons.pan_tool_rounded,
      color: Color(0xFFB71C1C),
    ),
    _EmergencyPhrase(
      text: "I'm in pain",
      icon: Icons.healing_rounded,
      color: Color(0xFF880E4F),
    ),
    _EmergencyPhrase(
      text: "I'm lost",
      icon: Icons.location_off_rounded,
      color: Color(0xFF1A237E),
    ),
    _EmergencyPhrase(
      text: "I'm overwhelmed",
      icon: Icons.sentiment_very_dissatisfied_rounded,
      color: Color(0xFF4A148C),
    ),
    _EmergencyPhrase(
      text: 'I need medical help',
      icon: Icons.local_hospital_rounded,
      color: Color(0xFF1B5E20),
    ),
    _EmergencyPhrase(
      text: 'Please call my carer',
      icon: Icons.phone_rounded,
      color: Color(0xFF0D47A1),
    ),
    _EmergencyPhrase(
      text: 'I cannot breathe properly',
      icon: Icons.air_rounded,
      color: Color(0xFFBF360C),
    ),
    _EmergencyPhrase(
      text: 'I need to leave now',
      icon: Icons.exit_to_app_rounded,
      color: Color(0xFF33691E),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.6,
      ),
      itemCount: _phrases.length,
      itemBuilder: (context, i) => _EmergencyButton(
        phrase: _phrases[i],
        onTap: () => onPhraseTap(_phrases[i].text),
      ),
    );
  }
}

class _EmergencyPhrase {
  final String text;
  final IconData icon;
  final Color color;
  const _EmergencyPhrase({
    required this.text,
    required this.icon,
    required this.color,
  });
}

class _EmergencyButton extends StatefulWidget {
  final _EmergencyPhrase phrase;
  final VoidCallback onTap;
  const _EmergencyButton({required this.phrase, required this.onTap});

  @override
  State<_EmergencyButton> createState() => _EmergencyButtonState();
}

class _EmergencyButtonState extends State<_EmergencyButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.phrase.text,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.94 : 1.0,
          duration: const Duration(milliseconds: 80),
          child: Container(
            decoration: BoxDecoration(
              color: widget.phrase.color,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withAlpha(0x66), width: 2),
              boxShadow: [
                BoxShadow(
                  color: widget.phrase.color.withAlpha(0x80),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 8,
              children: [
                Icon(widget.phrase.icon, color: Colors.white, size: 32),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    widget.phrase.text,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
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
      ),
    );
  }
}

// ── Call button ─────────────────────────────────────────────────────────────

class _CallButton extends StatelessWidget {
  final Animation<double> pulseAnimation;
  const _CallButton({required this.pulseAnimation});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ScaleTransition(
        scale: pulseAnimation,
        child: Semantics(
          button: true,
          label: 'Call emergency services',
          child: SizedBox(
            width: double.infinity,
            height: 64,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
              icon: const Icon(Icons.call_rounded, size: 28),
              label: const Text('CALL EMERGENCY SERVICES'),
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Call Emergency Services'),
                    content: const Text(
                      'This will call emergency services (999). Continue?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Call'),
                      ),
                    ],
                  ),
                );
                if (confirmed != true) return;
                TtsService.instance.speak('Calling emergency services');
                final uri = Uri.parse('tel:999');
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                } else if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Unable to make calls on this device'),
                    ),
                  );
                }
              },
            ),
          ),
        ),
      ),
    );
  }
}
