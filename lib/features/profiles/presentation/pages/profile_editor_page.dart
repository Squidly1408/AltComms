import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/constants/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/logger.dart';
import '../../../tts/data/tts_service.dart';
import '../../../tts/domain/entities/voice_settings.dart';
import '../../domain/entities/profile.dart';
import '../providers/profiles_provider.dart';

// ── Providers (file-scoped) ────────────────────────────────────────────────

final _voicesProvider = FutureProvider<List<VoiceInfo>>((ref) async {
  return TtsService.instance.getAvailableVoices();
});

// ── Page ───────────────────────────────────────────────────────────────────

class ProfileEditorPage extends ConsumerStatefulWidget {
  final int? profileId;
  const ProfileEditorPage({super.key, this.profileId});

  @override
  ConsumerState<ProfileEditorPage> createState() => _ProfileEditorPageState();
}

class _ProfileEditorPageState extends ConsumerState<ProfileEditorPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  // Personal
  ProfileType _type = ProfileType.child;
  String _language = 'en-AU';
  String? _avatarPath;
  bool _pickingAvatar = false;

  // Appearance
  ProfileSettings _settings = ProfileSettings.defaults;
  ProfileColorScheme _colorScheme = ProfileColorScheme.standard;
  double _fontScale = 1.0;

  // Voice
  String? _voiceId;
  String? _voiceName;

  // Accessibility
  AccessMethod _accessMethod = AccessMethod.touch;

  Profile? _existing;
  bool _isSaving = false;

  bool get _isEditMode => widget.profileId != null;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    if (_isEditMode) _loadExisting();
  }

  Future<void> _loadExisting() async {
    final profiles = ref.read(profileListProvider).valueOrNull ?? [];
    final existing = profiles.where((p) => p.id == widget.profileId).firstOrNull;
    if (existing != null && mounted) {
      setState(() {
        _existing = existing;
        _nameController.text = existing.name;
        _type = existing.type;
        _language = existing.language;
        _avatarPath = existing.avatarPath;
        _colorScheme = existing.colorScheme;
        _fontScale = existing.fontScale;
        _voiceId = existing.voiceId;
        _accessMethod = existing.accessMethod;
        _settings = existing.settings;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    setState(() => _pickingAvatar = true);
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (picked == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final photosDir = Directory('${dir.path}/profile_photos');
      await photosDir.create(recursive: true);
      final filename = 'avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final dest = '${photosDir.path}/$filename';
      await File(picked.path).copy(dest);
      if (mounted) setState(() => _avatarPath = dest);
    } catch (e) {
      AppLogger.warning('Avatar pick failed: $e');
    } finally {
      if (mounted) setState(() => _pickingAvatar = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      _tabController.animateTo(0);
      return;
    }
    setState(() => _isSaving = true);
    try {
      final updated = (_existing ?? _defaultProfile()).copyWith(
        name: _nameController.text.trim(),
        type: _type,
        language: _language,
        avatarPath: _avatarPath,
        colorScheme: _colorScheme,
        fontScale: _fontScale,
        voiceId: _voiceId,
        accessMethod: _accessMethod,
        settings: _settings.copyWith(
          speechRate: _settings.speechRate,
          speechPitch: _settings.speechPitch,
          speechVolume: _settings.speechVolume,
        ),
      );

      if (_isEditMode) {
        await ref.read(profileListProvider.notifier).updateProfile(updated);
        // Refresh active profile if we just edited it
        final active = ref.read(activeProfileProvider).valueOrNull;
        if (active?.id == updated.id) {
          await ref.read(activeProfileProvider.notifier).refresh();
          // Apply new TTS settings
          await TtsService.instance.applySettings(VoiceSettings(
            language: _language,
            voiceId: _voiceId,
            voiceName: _voiceName,
            speechRate: _settings.speechRate,
            pitch: _settings.speechPitch,
            volume: _settings.speechVolume,
          ));
        }
        if (mounted) context.pop();
      } else {
        await ref.read(profileListProvider.notifier).createProfile(
              name: _nameController.text.trim(),
              type: _type,
              language: _language,
            );
        // Fetch the created profile and update with full settings
        await ref.read(profileListProvider.notifier).load();
        final profiles = ref.read(profileListProvider).valueOrNull ?? [];
        if (profiles.isNotEmpty) {
          final created = profiles.last;
          await ref.read(profileListProvider.notifier).updateProfile(
                created.copyWith(
                  avatarPath: _avatarPath,
                  colorScheme: _colorScheme,
                  fontScale: _fontScale,
                  voiceId: _voiceId,
                  accessMethod: _accessMethod,
                  settings: _settings,
                ),
              );
          await ref.read(activeProfileProvider.notifier).switchTo(created.id);
          if (mounted) context.goNamed(RouteNames.communication);
        }
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Profile _defaultProfile() => Profile(
        id: 0,
        uuid: '',
        name: '',
        type: _type,
        language: _language,
        colorScheme: _colorScheme,
        fontScale: _fontScale,
        accessMethod: _accessMethod,
        isActive: false,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

  Future<void> _deleteProfile() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Profile'),
        content: Text(
          'Delete "${_existing?.name}"? This will permanently remove all boards and data for this profile.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && _existing != null && mounted) {
      await ref.read(profileListProvider.notifier).deleteProfile(_existing!.id);
      if (mounted) context.goNamed(RouteNames.profileSelection);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit Profile' : 'New Profile'),
        actions: [
          if (_isEditMode)
            IconButton(
              icon: Icon(Icons.delete_outline_rounded, color: theme.colorScheme.error),
              tooltip: 'Delete Profile',
              onPressed: _deleteProfile,
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.person_rounded), text: 'Personal'),
            Tab(icon: Icon(Icons.palette_rounded), text: 'Appearance'),
            Tab(icon: Icon(Icons.record_voice_over_rounded), text: 'Voice'),
            Tab(icon: Icon(Icons.accessibility_new_rounded), text: 'Access'),
          ],
        ),
      ),
      body: Form(
        key: _formKey,
        child: TabBarView(
          controller: _tabController,
          children: [
            _PersonalTab(
              nameController: _nameController,
              type: _type,
              language: _language,
              avatarPath: _avatarPath,
              pickingAvatar: _pickingAvatar,
              onTypeChanged: (t) => setState(() => _type = t),
              onLanguageChanged: (l) => setState(() => _language = l),
              onPickAvatar: _pickAvatar,
              onRemoveAvatar: () => setState(() => _avatarPath = null),
            ),
            _AppearanceTab(
              settings: _settings,
              colorScheme: _colorScheme,
              fontScale: _fontScale,
              onSettingsChanged: (s) => setState(() => _settings = s),
              onColorSchemeChanged: (c) => setState(() => _colorScheme = c),
              onFontScaleChanged: (v) => setState(() => _fontScale = v),
            ),
            _VoiceTab(
              language: _language,
              voiceId: _voiceId,
              settings: _settings,
              onVoiceChanged: (id, name) => setState(() {
                _voiceId = id;
                _voiceName = name;
              }),
              onSettingsChanged: (s) => setState(() => _settings = s),
            ),
            _AccessTab(
              accessMethod: _accessMethod,
              onChanged: (m) => setState(() => _accessMethod = m),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(_isEditMode ? 'Save Changes' : 'Create Profile'),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Personal tab ───────────────────────────────────────────────────────────

class _PersonalTab extends StatelessWidget {
  final TextEditingController nameController;
  final ProfileType type;
  final String language;
  final String? avatarPath;
  final bool pickingAvatar;
  final ValueChanged<ProfileType> onTypeChanged;
  final ValueChanged<String> onLanguageChanged;
  final VoidCallback onPickAvatar;
  final VoidCallback onRemoveAvatar;

  const _PersonalTab({
    required this.nameController,
    required this.type,
    required this.language,
    required this.avatarPath,
    required this.pickingAvatar,
    required this.onTypeChanged,
    required this.onLanguageChanged,
    required this.onPickAvatar,
    required this.onRemoveAvatar,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: AppInsets.page,
      children: [
        const SizedBox(height: 16),

        // ── Avatar ─────────────────────────────────────────────────────
        Center(
          child: Stack(
            children: [
              CircleAvatar(
                radius: 52,
                backgroundColor: theme.colorScheme.primaryContainer,
                backgroundImage: avatarPath != null
                    ? FileImage(File(avatarPath!)) as ImageProvider
                    : null,
                child: avatarPath == null
                    ? Icon(Icons.person_rounded,
                        size: 52, color: theme.colorScheme.onPrimaryContainer)
                    : null,
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: GestureDetector(
                  onTap: pickingAvatar ? null : onPickAvatar,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: theme.colorScheme.surface, width: 2),
                    ),
                    child: pickingAvatar
                        ? const Padding(
                            padding: EdgeInsets.all(8),
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.camera_alt_rounded,
                            size: 18, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),

        if (avatarPath != null)
          Center(
            child: TextButton.icon(
              onPressed: onRemoveAvatar,
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('Remove photo'),
              style: TextButton.styleFrom(
                  foregroundColor: theme.colorScheme.error),
            ),
          ),

        const SizedBox(height: AppSpacing.xl),

        // ── Name ───────────────────────────────────────────────────────
        TextFormField(
          controller: nameController,
          decoration: const InputDecoration(
            labelText: 'Profile Name',
            hintText: 'e.g. Liam, Sarah, Dr. Smith',
            prefixIcon: Icon(Icons.badge_rounded),
          ),
          textCapitalization: TextCapitalization.words,
          validator: (v) {
            if (v == null || v.trim().isEmpty) return 'Name is required';
            if (v.trim().length > 64) return 'Name is too long';
            return null;
          },
        ),

        const SizedBox(height: AppSpacing.xl),

        // ── Profile Type ───────────────────────────────────────────────
        _SectionLabel('Profile Type'),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ProfileType.values.map((t) {
            final selected = type == t;
            return Semantics(
              selected: selected,
              button: true,
              label: _typeLabel(t),
              child: FilterChip(
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    Icon(_typeIcon(t), size: 16),
                    Text(_typeLabel(t)),
                  ],
                ),
                selected: selected,
                onSelected: (_) => onTypeChanged(t),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: AppSpacing.xl),

        // ── Language ───────────────────────────────────────────────────
        _SectionLabel('Primary Language'),
        const SizedBox(height: AppSpacing.sm),
        _LanguageSelector(selected: language, onChanged: onLanguageChanged),

        const SizedBox(height: AppSpacing.xxxl),
      ],
    );
  }

  String _typeLabel(ProfileType t) => switch (t) {
        ProfileType.child => 'Child',
        ProfileType.adult => 'Adult',
        ProfileType.therapist => 'Therapist',
        ProfileType.parent => 'Parent',
        ProfileType.teacher => 'Teacher',
      };

  IconData _typeIcon(ProfileType t) => switch (t) {
        ProfileType.child => Icons.child_care_rounded,
        ProfileType.adult => Icons.person_rounded,
        ProfileType.therapist => Icons.medical_services_rounded,
        ProfileType.parent => Icons.family_restroom_rounded,
        ProfileType.teacher => Icons.school_rounded,
      };
}

// ── Appearance tab ─────────────────────────────────────────────────────────

class _AppearanceTab extends StatelessWidget {
  final ProfileSettings settings;
  final ProfileColorScheme colorScheme;
  final double fontScale;
  final ValueChanged<ProfileSettings> onSettingsChanged;
  final ValueChanged<ProfileColorScheme> onColorSchemeChanged;
  final ValueChanged<double> onFontScaleChanged;

  const _AppearanceTab({
    required this.settings,
    required this.colorScheme,
    required this.fontScale,
    required this.onSettingsChanged,
    required this.onColorSchemeChanged,
    required this.onFontScaleChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: AppInsets.page,
      children: [
        const SizedBox(height: 16),

        // ── Button Shape ────────────────────────────────────────────────
        _SectionLabel('Button Shape'),
        const SizedBox(height: AppSpacing.sm),
        _ButtonShapeSelector(
          selected: settings.buttonShape,
          onChanged: (s) => onSettingsChanged(settings.copyWith(buttonShape: s)),
        ),

        const SizedBox(height: AppSpacing.xl),

        // ── Symbol Label ────────────────────────────────────────────────
        _SectionLabel('Symbol Label'),
        const SizedBox(height: AppSpacing.sm),
        _LabelPositionSelector(
          selected: settings.labelPosition,
          onChanged: (p) => onSettingsChanged(settings.copyWith(labelPosition: p)),
        ),

        const SizedBox(height: AppSpacing.xl),

        // ── Symbol Spacing ──────────────────────────────────────────────
        _SectionLabel('Symbol Spacing  —  ${settings.gridGap.round()} px'),
        Slider(
          value: settings.gridGap,
          min: 4,
          max: 20,
          divisions: 16,
          label: '${settings.gridGap.round()} px',
          onChanged: (v) => onSettingsChanged(settings.copyWith(gridGap: v)),
        ),

        const SizedBox(height: AppSpacing.xl),

        // ── Font Scale ──────────────────────────────────────────────────
        _SectionLabel('Symbol Text Size  —  ${(fontScale * 100).round()}%'),
        Slider(
          value: fontScale,
          min: 0.7,
          max: 2.0,
          divisions: 13,
          label: '${(fontScale * 100).round()}%',
          onChanged: onFontScaleChanged,
        ),

        const SizedBox(height: AppSpacing.xl),

        // ── Colour Theme ────────────────────────────────────────────────
        _SectionLabel('Colour Theme'),
        const SizedBox(height: AppSpacing.sm),
        _ThemeSelector(
          selected: colorScheme,
          onChanged: onColorSchemeChanged,
        ),

        const SizedBox(height: AppSpacing.xl),

        // ── Accent Colour ───────────────────────────────────────────────
        _SectionLabel('Accent Colour'),
        const SizedBox(height: AppSpacing.sm),
        _AccentColorPicker(
          selected: settings.accentColorValue,
          onChanged: (v) => v == null
              ? onSettingsChanged(settings.copyWith(clearAccentColor: true))
              : onSettingsChanged(settings.copyWith(accentColorValue: v)),
        ),

        const SizedBox(height: AppSpacing.xxxl),
      ],
    );
  }
}

// ── Voice tab ──────────────────────────────────────────────────────────────

class _VoiceTab extends ConsumerWidget {
  final String language;
  final String? voiceId;
  final ProfileSettings settings;
  final void Function(String? id, String? name) onVoiceChanged;
  final ValueChanged<ProfileSettings> onSettingsChanged;

  const _VoiceTab({
    required this.language,
    required this.voiceId,
    required this.settings,
    required this.onVoiceChanged,
    required this.onSettingsChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final voicesAsync = ref.watch(_voicesProvider);
    final theme = Theme.of(context);

    return ListView(
      padding: AppInsets.page,
      children: [
        const SizedBox(height: 16),

        // ── Voice selector ─────────────────────────────────────────────
        _SectionLabel('Voice'),
        const SizedBox(height: AppSpacing.sm),
        voicesAsync.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => Text('Could not load voices',
              style: TextStyle(color: theme.colorScheme.error)),
          data: (voices) {
            final filtered = voices
                .where((v) => v.locale.toLowerCase().startsWith(
                    language.split('-').first.toLowerCase()))
                .toList();
            final all = filtered.isEmpty ? voices : filtered;

            return DropdownButtonFormField<String?>(
              initialValue: voiceId,
              isExpanded: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.record_voice_over_rounded),
                hintText: 'System default',
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('System default'),
                ),
                ...all.map((v) => DropdownMenuItem<String?>(
                      value: v.name,
                      child: Row(
                        children: [
                          Expanded(child: Text(v.name, overflow: TextOverflow.ellipsis)),
                          const SizedBox(width: 8),
                          Text(
                            v.locale,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.outline,
                            ),
                          ),
                          if (v.isNetworkConnectionRequired) ...[
                            const SizedBox(width: 4),
                            Icon(Icons.wifi_rounded,
                                size: 14, color: theme.colorScheme.outline),
                          ],
                        ],
                      ),
                    )),
              ],
              onChanged: (id) {
                final voice = all.where((v) => v.name == id).firstOrNull;
                onVoiceChanged(id, voice?.name);
              },
            );
          },
        ),

        const SizedBox(height: AppSpacing.sm),
        FilledButton.tonalIcon(
          onPressed: () async {
            await TtsService.instance.applySettings(VoiceSettings(
              language: language,
              voiceId: voiceId,
              speechRate: settings.speechRate,
              pitch: settings.speechPitch,
              volume: settings.speechVolume,
            ));
            await TtsService.instance.speak(
              'Hello! This is how I will sound when we communicate together.',
            );
          },
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Preview Voice'),
        ),

        const SizedBox(height: AppSpacing.xl),

        // ── Speech Rate ────────────────────────────────────────────────
        _SectionLabel('Speech Rate  —  ${_rateLabel(settings.speechRate)}'),
        Slider(
          value: settings.speechRate,
          min: 0.1,
          max: 1.0,
          divisions: 18,
          label: _rateLabel(settings.speechRate),
          onChanged: (v) => onSettingsChanged(settings.copyWith(speechRate: v)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Very slow', style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.outline)),
              Text('Very fast', style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.outline)),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.xl),

        // ── Pitch ──────────────────────────────────────────────────────
        _SectionLabel('Pitch  —  ${(settings.speechPitch * 100).round()}%'),
        Row(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Icon(Icons.arrow_downward_rounded,
                  size: 18, color: theme.colorScheme.outline),
            ),
            Expanded(
              child: Slider(
                value: settings.speechPitch,
                min: 0.5,
                max: 2.0,
                divisions: 15,
                label: '${(settings.speechPitch * 100).round()}%',
                onChanged: (v) =>
                    onSettingsChanged(settings.copyWith(speechPitch: v)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Icon(Icons.arrow_upward_rounded,
                  size: 18, color: theme.colorScheme.outline),
            ),
          ],
        ),

        const SizedBox(height: AppSpacing.xl),

        // ── Volume ─────────────────────────────────────────────────────
        _SectionLabel('Volume  —  ${(settings.speechVolume * 100).round()}%'),
        Row(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Icon(Icons.volume_down_rounded,
                  size: 18, color: theme.colorScheme.outline),
            ),
            Expanded(
              child: Slider(
                value: settings.speechVolume,
                min: 0.0,
                max: 1.0,
                divisions: 10,
                label: '${(settings.speechVolume * 100).round()}%',
                onChanged: (v) =>
                    onSettingsChanged(settings.copyWith(speechVolume: v)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Icon(Icons.volume_up_rounded,
                  size: 18, color: theme.colorScheme.outline),
            ),
          ],
        ),

        const SizedBox(height: AppSpacing.xxxl),
      ],
    );
  }

  String _rateLabel(double rate) {
    if (rate < 0.2) return 'Very slow';
    if (rate < 0.4) return 'Slow';
    if (rate < 0.6) return 'Normal';
    if (rate < 0.8) return 'Fast';
    return 'Very fast';
  }
}

// ── Access tab ─────────────────────────────────────────────────────────────

class _AccessTab extends StatelessWidget {
  final AccessMethod accessMethod;
  final ValueChanged<AccessMethod> onChanged;

  const _AccessTab({required this.accessMethod, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: AppInsets.page,
      children: [
        const SizedBox(height: 16),
        _SectionLabel('Input Method'),
        const SizedBox(height: AppSpacing.sm),
        ...AccessMethod.values.map((m) {
          final selected = accessMethod == m;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Semantics(
              selected: selected,
              child: ListTile(
                leading: Icon(_methodIcon(m),
                    color: selected
                        ? Theme.of(context).colorScheme.primary
                        : null),
                title: Text(_methodTitle(m),
                    style: selected
                        ? TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.primary)
                        : null),
                subtitle: Text(_methodSubtitle(m)),
                trailing: selected
                    ? Icon(Icons.check_circle_rounded,
                        color: Theme.of(context).colorScheme.primary)
                    : const Icon(Icons.radio_button_unchecked_rounded),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: selected
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.outlineVariant,
                    width: selected ? 2 : 1,
                  ),
                ),
                selected: selected,
                tileColor: selected
                    ? Theme.of(context).colorScheme.primaryContainer.withAlpha(0x66)
                    : null,
                onTap: () => onChanged(m),
              ),
            ),
          );
        }),
        const SizedBox(height: AppSpacing.xxxl),
      ],
    );
  }

  IconData _methodIcon(AccessMethod m) => switch (m) {
        AccessMethod.touch => Icons.touch_app_rounded,
        AccessMethod.switchScan => Icons.swap_horiz_rounded,
        AccessMethod.keyboard => Icons.keyboard_rounded,
        AccessMethod.eyeTracking => Icons.visibility_rounded,
        AccessMethod.headTracking => Icons.face_rounded,
      };

  String _methodTitle(AccessMethod m) => switch (m) {
        AccessMethod.touch => 'Direct Touch',
        AccessMethod.switchScan => 'Switch Scanning',
        AccessMethod.keyboard => 'Keyboard / Pointer',
        AccessMethod.eyeTracking => 'Eye Tracking',
        AccessMethod.headTracking => 'Head Tracking',
      };

  String _methodSubtitle(AccessMethod m) => switch (m) {
        AccessMethod.touch => 'Tap symbols directly on the screen',
        AccessMethod.switchScan => 'Use one or two switches to scan and select',
        AccessMethod.keyboard => 'Navigate with tab, arrow keys, or a pointer device',
        AccessMethod.eyeTracking => 'Dwell-time gaze selection via eye tracking hardware',
        AccessMethod.headTracking => 'Head movement via front-facing camera or hardware',
      };
}

// ── Shared sub-widgets ─────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
            ),
      );
}

// ── Button shape selector ──────────────────────────────────────────────────

class _ButtonShapeSelector extends StatelessWidget {
  final ButtonShape selected;
  final ValueChanged<ButtonShape> onChanged;

  const _ButtonShapeSelector({
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 12,
      children: ButtonShape.values.map((shape) {
        final isSelected = selected == shape;
        return Expanded(
          child: Semantics(
            selected: isSelected,
            button: true,
            label: _label(shape),
            child: GestureDetector(
              onTap: () => onChanged(shape),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Theme.of(context).colorScheme.primaryContainer
                      : Theme.of(context).colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.outlineVariant,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Column(
                  spacing: 6,
                  children: [
                    _ShapePreview(shape: shape, isSelected: isSelected),
                    Text(
                      _label(shape),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            fontWeight: isSelected ? FontWeight.w700 : null,
                            color: isSelected
                                ? Theme.of(context).colorScheme.primary
                                : null,
                          ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  String _label(ButtonShape s) => switch (s) {
        ButtonShape.sharp => 'Square',
        ButtonShape.rounded => 'Rounded',
        ButtonShape.bubbly => 'Bubbly',
        ButtonShape.soft => 'Soft',
        ButtonShape.circle => 'Circle',
      };
}

class _ShapePreview extends StatelessWidget {
  final ButtonShape shape;
  final bool isSelected;

  const _ShapePreview({required this.shape, required this.isSelected});

  @override
  Widget build(BuildContext context) {
    const size = 36.0;
    final color = isSelected
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.outline;

    final radius = switch (shape) {
      ButtonShape.sharp => BorderRadius.circular(3),
      ButtonShape.rounded => BorderRadius.circular(8),
      ButtonShape.bubbly => BorderRadius.circular(12),
      ButtonShape.soft => BorderRadius.circular(size * 0.28),
      ButtonShape.circle => BorderRadius.circular(size / 2),
    };

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withAlpha(0x33),
        borderRadius: radius,
        border: Border.all(color: color, width: 2),
      ),
    );
  }
}

// ── Label position selector ────────────────────────────────────────────────

class _LabelPositionSelector extends StatelessWidget {
  final LabelPosition selected;
  final ValueChanged<LabelPosition> onChanged;

  const _LabelPositionSelector({
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<LabelPosition>(
      segments: const [
        ButtonSegment(
          value: LabelPosition.top,
          icon: Icon(Icons.vertical_align_top_rounded),
          label: Text('Top'),
        ),
        ButtonSegment(
          value: LabelPosition.bottom,
          icon: Icon(Icons.vertical_align_bottom_rounded),
          label: Text('Bottom'),
        ),
        ButtonSegment(
          value: LabelPosition.hidden,
          icon: Icon(Icons.image_rounded),
          label: Text('Hidden'),
        ),
      ],
      selected: {selected},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}

// ── Theme selector ─────────────────────────────────────────────────────────

class _ThemeSelector extends StatelessWidget {
  final ProfileColorScheme selected;
  final ValueChanged<ProfileColorScheme> onChanged;

  const _ThemeSelector({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: ProfileColorScheme.values.map((scheme) {
        final isSelected = selected == scheme;
        return Semantics(
          selected: isSelected,
          button: true,
          label: _label(scheme),
          child: FilterChip(
            label: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                _ColorDot(color: _dotColor(scheme)),
                Text(_label(scheme)),
              ],
            ),
            selected: isSelected,
            onSelected: (_) => onChanged(scheme),
          ),
        );
      }).toList(),
    );
  }

  String _label(ProfileColorScheme s) => switch (s) {
        ProfileColorScheme.standard => 'Standard',
        ProfileColorScheme.highContrast => 'High Contrast',
        ProfileColorScheme.calm => 'Calm',
        ProfileColorScheme.custom => 'Custom',
      };

  Color _dotColor(ProfileColorScheme s) => switch (s) {
        ProfileColorScheme.standard => const Color(0xFF1565C0),
        ProfileColorScheme.highContrast => Colors.yellow,
        ProfileColorScheme.calm => const Color(0xFF5B8A6C),
        ProfileColorScheme.custom => Colors.purple,
      };
}

class _ColorDot extends StatelessWidget {
  final Color color;
  const _ColorDot({required this.color});

  @override
  Widget build(BuildContext context) => Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant, width: 1),
        ),
      );
}

// ── Accent colour picker ───────────────────────────────────────────────────

class _AccentColorPicker extends StatelessWidget {
  final int? selected;
  final ValueChanged<int?> onChanged;

  const _AccentColorPicker({required this.selected, required this.onChanged});

  static const _presets = [
    (0xFF1565C0, 'Blue'),
    (0xFF00695C, 'Teal'),
    (0xFF2E7D32, 'Green'),
    (0xFF6A1B9A, 'Purple'),
    (0xFFE65100, 'Orange'),
    (0xFFC62828, 'Red'),
    (0xFF37474F, 'Slate'),
    (0xFFF9A825, 'Amber'),
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        // "None" option
        Semantics(
          selected: selected == null,
          button: true,
          label: 'Default accent colour',
          child: GestureDetector(
            onTap: () => onChanged(null),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected == null
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.outlineVariant,
                  width: selected == null ? 3 : 1.5,
                ),
                gradient: const SweepGradient(colors: [
                  Colors.red, Colors.orange, Colors.yellow,
                  Colors.green, Colors.blue, Colors.purple, Colors.red,
                ]),
              ),
              child: selected == null
                  ? Icon(Icons.check_rounded,
                      color: Colors.white, size: 18,
                      shadows: const [Shadow(blurRadius: 4, color: Colors.black54)])
                  : null,
            ),
          ),
        ),
        ..._presets.map((pair) {
          final color = Color(pair.$1);
          final isSelected = selected == pair.$1;
          return Semantics(
            selected: isSelected,
            button: true,
            label: pair.$2,
            child: GestureDetector(
              onTap: () => onChanged(pair.$1),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected
                        ? Theme.of(context).colorScheme.onSurface
                        : Colors.transparent,
                    width: 3,
                  ),
                  boxShadow: isSelected
                      ? [BoxShadow(color: color.withAlpha(0x66), blurRadius: 6)]
                      : null,
                ),
                child: isSelected
                    ? const Icon(Icons.check_rounded, color: Colors.white, size: 20)
                    : null,
              ),
            ),
          );
        }),
      ],
    );
  }
}

// ── Language selector ──────────────────────────────────────────────────────

class _LanguageSelector extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onChanged;

  static const _languages = [
    ('en-AU', 'English (Australia)'),
    ('en-US', 'English (US)'),
    ('en-GB', 'English (UK)'),
    ('es-ES', 'Spanish'),
    ('fr-FR', 'French'),
    ('de-DE', 'German'),
    ('it-IT', 'Italian'),
    ('pt-BR', 'Portuguese (Brazil)'),
    ('ar-SA', 'Arabic'),
    ('zh-CN', 'Chinese (Simplified)'),
    ('ja-JP', 'Japanese'),
    ('ko-KR', 'Korean'),
    ('nl-NL', 'Dutch'),
    ('pl-PL', 'Polish'),
    ('sv-SE', 'Swedish'),
  ];

  const _LanguageSelector({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: _languages.any((l) => l.$1 == selected) ? selected : 'en-AU',
      isExpanded: true,
      items: _languages
          .map((l) => DropdownMenuItem(value: l.$1, child: Text(l.$2)))
          .toList(),
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
      decoration: const InputDecoration(
        prefixIcon: Icon(Icons.language_rounded),
      ),
    );
  }
}
