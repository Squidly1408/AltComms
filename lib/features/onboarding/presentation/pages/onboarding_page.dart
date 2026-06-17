import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/route_names.dart';
import '../../../../core/storage/preferences_storage.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../profiles/domain/entities/profile.dart';
import '../../../profiles/presentation/providers/profiles_provider.dart';

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  final int _totalPages = 3;

  // Page 2 — profile creation form state
  final _nameController = TextEditingController();
  ProfileType _profileType = ProfileType.child;
  String _language = 'en-AU';
  bool _isCreating = false;

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _next() {
    if (_currentPage < _totalPages - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _finish() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a name to continue.')),
      );
      return;
    }

    setState(() => _isCreating = true);

    try {
      await ref.read(profileListProvider.notifier).createProfile(
            name: _nameController.text.trim(),
            type: _profileType,
            language: _language,
          );

      final profiles = ref.read(profileListProvider).valueOrNull ?? [];
      if (profiles.isNotEmpty) {
        await ref.read(activeProfileProvider.notifier).switchTo(profiles.last.id);
      }

      await PreferencesStorage.instance.setOnboardingComplete();

      if (mounted) context.goNamed(RouteNames.communication);
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Progress indicator
            Padding(
              padding: const EdgeInsets.all(AppSpacing.base),
              child: Row(
                spacing: 8,
                children: List.generate(_totalPages, (i) => Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    height: 4,
                    decoration: BoxDecoration(
                      color: i <= _currentPage
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                )),
              ),
            ),

            // Pages
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (i) => setState(() => _currentPage = i),
                children: [
                  _WelcomePage(onNext: _next),
                  _FeaturesPage(onNext: _next),
                  _CreateProfilePage(
                    nameController: _nameController,
                    profileType: _profileType,
                    language: _language,
                    isCreating: _isCreating,
                    onTypeChanged: (t) => setState(() => _profileType = t),
                    onLanguageChanged: (l) => setState(() => _language = l),
                    onFinish: _finish,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Page 1 — Welcome ───────────────────────────────────────────────────────

class _WelcomePage extends StatelessWidget {
  final VoidCallback onNext;
  const _WelcomePage({required this.onNext});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.brandPrimary, AppColors.brandAccent],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(32),
              boxShadow: [
                BoxShadow(
                  color: AppColors.brandPrimary.withAlpha(0x4D),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(Icons.record_voice_over_rounded,
                color: Colors.white, size: 60),
          ),
          const SizedBox(height: AppSpacing.xxl),
          Text(
            'Welcome to AltComms',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.base),
          Text(
            'A powerful, private AAC communication app — fully offline, fully yours.',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.outline,
              height: 1.6,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xxxl),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: onNext,
              child: const Text('Get Started'),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Page 2 — Features ──────────────────────────────────────────────────────

class _FeaturesPage extends StatelessWidget {
  final VoidCallback onNext;
  const _FeaturesPage({required this.onNext});

  static const _features = [
    (Icons.grid_view_rounded, 'Symbol Boards',
        'Tap symbols to build messages. Navigate boards with a single tap.'),
    (Icons.volume_up_rounded, 'Offline Text-to-Speech',
        "Speaks your message using your device's built-in voices. No internet required."),
    (Icons.people_rounded, 'Multiple Profiles',
        'Each person has their own vocabulary, voice, and layout settings.'),
    (Icons.lock_rounded, 'Privacy First',
        'All data stays on your device. No accounts, no tracking, no cloud required.'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpacing.xl),
          Text('What AltComms does',
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: AppSpacing.xl),
          Expanded(
            child: ListView.separated(
              itemCount: _features.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AppSpacing.base),
              itemBuilder: (context, i) {
                final f = _features[i];
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.base,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(f.$1,
                          color: theme.colorScheme.onPrimaryContainer),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(f.$2,
                              style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text(f.$3,
                              style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.outline,
                                  height: 1.4)),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: onNext,
              child: const Text('Create Your First Profile'),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Page 3 — Create Profile ────────────────────────────────────────────────

class _CreateProfilePage extends StatelessWidget {
  final TextEditingController nameController;
  final ProfileType profileType;
  final String language;
  final bool isCreating;
  final ValueChanged<ProfileType> onTypeChanged;
  final ValueChanged<String> onLanguageChanged;
  final VoidCallback onFinish;

  static const _languages = [
    ('en-AU', 'English (Australia)'),
    ('en-US', 'English (US)'),
    ('en-GB', 'English (UK)'),
    ('es-ES', 'Spanish'),
    ('fr-FR', 'French'),
    ('de-DE', 'German'),
    ('pt-BR', 'Portuguese (Brazil)'),
  ];

  const _CreateProfilePage({
    required this.nameController,
    required this.profileType,
    required this.language,
    required this.isCreating,
    required this.onTypeChanged,
    required this.onLanguageChanged,
    required this.onFinish,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpacing.base),
          Text('Create your profile',
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: AppSpacing.sm),
          Text('You can add more profiles later in Settings.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.outline,
              )),
          const SizedBox(height: AppSpacing.xxl),

          // Name
          TextField(
            controller: nameController,
            decoration: const InputDecoration(
              labelText: 'Name',
              hintText: 'e.g. Liam, Sarah, James',
              prefixIcon: Icon(Icons.person_rounded),
            ),
            textCapitalization: TextCapitalization.words,
            autofocus: true,
          ),
          const SizedBox(height: AppSpacing.xl),

          // Type
          Text('Profile type',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ProfileType.values.map((t) {
              final label = switch (t) {
                ProfileType.child => 'Child',
                ProfileType.adult => 'Adult',
                ProfileType.therapist => 'Therapist',
                ProfileType.parent => 'Parent',
                ProfileType.teacher => 'Teacher',
              };
              return Semantics(
                selected: profileType == t,
                button: true,
                label: label,
                child: FilterChip(
                  label: Text(label),
                  selected: profileType == t,
                  onSelected: (_) => onTypeChanged(t),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Language
          Text('Language',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<String>(
            initialValue:
                _languages.any((l) => l.$1 == language) ? language : 'en-AU',
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.language_rounded),
            ),
            items: _languages
                .map((l) => DropdownMenuItem(
                    value: l.$1, child: Text(l.$2)))
                .toList(),
            onChanged: (v) {
              if (v != null) onLanguageChanged(v);
            },
          ),
          const SizedBox(height: AppSpacing.xxxl),

          // Finish
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: isCreating ? null : onFinish,
              icon: isCreating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.check_rounded),
              label: const Text('Start Communicating'),
            ),
          ),
        ],
      ),
    );
  }
}
