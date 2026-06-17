import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/haptics.dart';
import '../../../tts/data/tts_service.dart';

/// Healthcare communication boards: symptoms, pain, medications, doctor mode,
/// emergency, hospital communication.
class HealthcarePage extends ConsumerStatefulWidget {
  const HealthcarePage({super.key});

  @override
  ConsumerState<HealthcarePage> createState() => _HealthcarePageState();
}

class _HealthcarePageState extends ConsumerState<HealthcarePage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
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
        title: const Text('Healthcare'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Symptoms'),
            Tab(text: 'Doctor'),
            Tab(text: 'Hospital'),
            Tab(text: 'Emergency'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _SymptomsBoard(onSpeak: _speak),
          _DoctorBoard(onSpeak: _speak),
          _HospitalBoard(onSpeak: _speak),
          _MedicalEmergencyBoard(onSpeak: _speak),
        ],
      ),
    );
  }
}

// ── Symptoms board ────────────────────────────────────────────────────────────

class _SymptomsBoard extends StatelessWidget {
  final void Function(String) onSpeak;
  const _SymptomsBoard({required this.onSpeak});

  static const _symptoms = [
    _HCard('My head hurts', Icons.psychology_rounded, Color(0xFF6A1B9A)),
    _HCard('My stomach hurts', Icons.sick_rounded, Color(0xFFE64A19)),
    _HCard('I feel sick', Icons.sentiment_very_dissatisfied_rounded, Color(0xFF1B5E20)),
    _HCard('I have a temperature', Icons.thermostat_rounded, Color(0xFFB71C1C)),
    _HCard('I cannot breathe properly', Icons.air_rounded, Color(0xFF1565C0)),
    _HCard('I feel dizzy', Icons.rotate_right_rounded, Color(0xFF4E342E)),
    _HCard('My throat hurts', Icons.record_voice_over_rounded, Color(0xFF880E4F)),
    _HCard("I can't eat", Icons.no_food_rounded, Color(0xFF37474F)),
    _HCard("I can't sleep", Icons.bedtime_off_rounded, Color(0xFF283593)),
    _HCard('I have a rash', Icons.healing_rounded, Color(0xFFBF360C)),
    _HCard('I am in pain', Icons.warning_rounded, Color(0xFFB71C1C)),
    _HCard('I feel better', Icons.sentiment_satisfied_rounded, Color(0xFF2E7D32)),
  ];

  @override
  Widget build(BuildContext context) => _HealthGrid(items: _symptoms, onTap: onSpeak);
}

// ── Doctor board ──────────────────────────────────────────────────────────────

class _DoctorBoard extends StatelessWidget {
  final void Function(String) onSpeak;
  const _DoctorBoard({required this.onSpeak});

  static const _phrases = [
    _HCard('I have an appointment', Icons.calendar_today_rounded, Color(0xFF1565C0)),
    _HCard('Can you explain that again?', Icons.help_rounded, Color(0xFF6A1B9A)),
    _HCard('I take this medication', Icons.medication_rounded, Color(0xFF1B5E20)),
    _HCard('I am allergic to', Icons.warning_rounded, Color(0xFFB71C1C)),
    _HCard('How long will this take?', Icons.timer_rounded, Color(0xFF4E342E)),
    _HCard('Does this have side effects?', Icons.info_rounded, Color(0xFF37474F)),
    _HCard('I need a referral', Icons.send_rounded, Color(0xFF283593)),
    _HCard('I need a prescription', Icons.receipt_long_rounded, Color(0xFF880E4F)),
    _HCard('I have had this before', Icons.history_rounded, Color(0xFF4A148C)),
    _HCard('I am feeling better', Icons.thumb_up_rounded, Color(0xFF2E7D32)),
    _HCard('This started yesterday', Icons.today_rounded, Color(0xFFE64A19)),
    _HCard('Can I have a carer present?', Icons.people_rounded, Color(0xFF00695C)),
  ];

  @override
  Widget build(BuildContext context) => _HealthGrid(items: _phrases, onTap: onSpeak);
}

// ── Hospital board ────────────────────────────────────────────────────────────

class _HospitalBoard extends StatelessWidget {
  final void Function(String) onSpeak;
  const _HospitalBoard({required this.onSpeak});

  static const _phrases = [
    _HCard('I need a nurse', Icons.local_hospital_rounded, Color(0xFF1565C0)),
    _HCard('I need pain relief', Icons.healing_rounded, Color(0xFFB71C1C)),
    _HCard('I need to use the toilet', Icons.wc_rounded, Color(0xFF4E342E)),
    _HCard('I am cold', Icons.ac_unit_rounded, Color(0xFF1A237E)),
    _HCard('I am hot', Icons.wb_sunny_rounded, Color(0xFFE64A19)),
    _HCard('I am thirsty', Icons.water_drop_rounded, Color(0xFF1565C0)),
    _HCard('I am hungry', Icons.restaurant_rounded, Color(0xFF2E7D32)),
    _HCard('Where am I?', Icons.place_rounded, Color(0xFF6A1B9A)),
    _HCard('Can someone stay with me?', Icons.people_rounded, Color(0xFF1B5E20)),
    _HCard('I am scared', Icons.sentiment_very_dissatisfied_rounded, Color(0xFF880E4F)),
    _HCard('Can you turn down the lights?', Icons.light_mode_rounded, Color(0xFF37474F)),
    _HCard('Can you reduce the noise?', Icons.volume_off_rounded, Color(0xFF4E342E)),
  ];

  @override
  Widget build(BuildContext context) => _HealthGrid(items: _phrases, onTap: onSpeak);
}

// ── Medical emergency board ───────────────────────────────────────────────────

class _MedicalEmergencyBoard extends StatelessWidget {
  final void Function(String) onSpeak;
  const _MedicalEmergencyBoard({required this.onSpeak});

  static const _phrases = [
    _HCard('Call an ambulance', Icons.local_hospital_rounded, Color(0xFFB71C1C)),
    _HCard('I am having an allergic reaction', Icons.warning_rounded, Color(0xFFB71C1C)),
    _HCard('I need my EpiPen', Icons.medical_services_rounded, Color(0xFFE64A19)),
    _HCard('I have a seizure condition', Icons.bolt_rounded, Color(0xFF6A1B9A)),
    _HCard("I can't breathe", Icons.air_rounded, Color(0xFF1565C0)),
    _HCard('I have diabetes', Icons.monitor_heart_rounded, Color(0xFF1B5E20)),
    _HCard('My blood sugar is low', Icons.water_drop_rounded, Color(0xFFE64A19)),
    _HCard('I am unconscious — call 999', Icons.emergency_rounded, Color(0xFFB71C1C)),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          color: Colors.red.shade900,
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: const Text(
            '⚠ MEDICAL EMERGENCY PHRASES',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 14,
              letterSpacing: 1,
            ),
          ),
        ),
        Expanded(child: _HealthGrid(items: _phrases, onTap: onSpeak)),
      ],
    );
  }
}

// ── Shared grid ───────────────────────────────────────────────────────────────

class _HCard {
  final String label;
  final IconData icon;
  final Color color;
  const _HCard(this.label, this.icon, this.color);
}

class _HealthGrid extends StatelessWidget {
  final List<_HCard> items;
  final void Function(String) onTap;
  const _HealthGrid({required this.items, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(AppSpacing.base),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.95,
      ),
      itemCount: items.length,
      itemBuilder: (context, i) => _HealthButton(
        card: items[i],
        onTap: () => onTap(items[i].label),
      ),
    );
  }
}

class _HealthButton extends StatefulWidget {
  final _HCard card;
  final VoidCallback onTap;
  const _HealthButton({required this.card, required this.onTap});

  @override
  State<_HealthButton> createState() => _HealthButtonState();
}

class _HealthButtonState extends State<_HealthButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.card.label,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.93 : 1.0,
          duration: const Duration(milliseconds: 80),
          child: Container(
            decoration: BoxDecoration(
              color: widget.card.color,
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              border: Border.all(
                color: Colors.white.withAlpha(0x33),
                width: 1.5,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 6,
              children: [
                Icon(widget.card.icon, color: Colors.white, size: 30),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    widget.card.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 3,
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
