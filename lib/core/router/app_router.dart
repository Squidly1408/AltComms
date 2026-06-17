import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../constants/route_names.dart';
import '../storage/preferences_storage.dart';
import '../../features/analytics/presentation/pages/analytics_page.dart';
import '../../features/caregiver/presentation/pages/caregiver_dashboard_page.dart';
import '../../features/communication/presentation/pages/communication_page.dart';
import '../../features/emergency/presentation/pages/emergency_page.dart';
import '../../features/feelings/presentation/pages/feelings_page.dart';
import '../../features/healthcare/presentation/pages/healthcare_page.dart';
import '../../features/keyboard_mode/presentation/pages/keyboard_mode_page.dart';
import '../../features/neurodiversity/presentation/pages/neurodiversity_page.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../../features/profiles/presentation/pages/profile_editor_page.dart';
import '../../features/profiles/presentation/pages/profile_selection_page.dart';
import '../../features/quick_phrases/presentation/pages/quick_phrases_page.dart';
import '../../features/schedules/presentation/pages/schedules_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/social_stories/presentation/pages/social_stories_page.dart';
import '../../features/boards/presentation/pages/board_editor_page.dart';
import '../../features/education/presentation/pages/education_page.dart';
import '../../features/settings/presentation/pages/backup_restore_page.dart';
import '../../features/settings/presentation/pages/security_settings_page.dart';
import '../../features/symbols/presentation/pages/symbol_library_page.dart';
import '../../features/tts/presentation/pages/voice_settings_page.dart';
import '../../features/settings/presentation/providers/scanning_provider.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: RoutePaths.splash,
    debugLogDiagnostics: false,
    redirect: _redirect,
    routes: _routes,
  );
});

String? _redirect(BuildContext context, GoRouterState state) {
  final prefs = PreferencesStorage.instance;
  final onboardingDone = prefs.onboardingComplete;
  final hasActiveProfile = prefs.activeProfileId != null;

  final location = state.uri.path;

  // Always allow these routes through
  if (location == RoutePaths.onboarding) return null;
  if (location.startsWith('/settings')) return null;
  if (location.startsWith('/profiles')) return null;

  // First launch → onboarding
  if (!onboardingDone) return RoutePaths.onboarding;

  // Onboarding done but no active profile → profile selection
  if (!hasActiveProfile && location != RoutePaths.profileSelection) {
    return RoutePaths.profileSelection;
  }

  // Splash → communication
  if (location == RoutePaths.splash) return RoutePaths.communication;

  return null;
}

final _routes = <RouteBase>[
  // Splash (redirect handles real destination)
  GoRoute(
    path: RoutePaths.splash,
    name: RouteNames.splash,
    builder: (_, _) => const _SplashScreen(),
  ),

  // Onboarding
  GoRoute(
    path: RoutePaths.onboarding,
    name: RouteNames.onboarding,
    builder: (_, _) => const OnboardingPage(),
  ),

  // Communication (main AAC screen)
  GoRoute(
    path: RoutePaths.communication,
    name: RouteNames.communication,
    builder: (_, _) => const CommunicationPage(),
  ),

  // Profiles
  GoRoute(
    path: RoutePaths.profileSelection,
    name: RouteNames.profileSelection,
    builder: (_, _) => const ProfileSelectionPage(),
    routes: [
      GoRoute(
        path: 'new',
        name: RouteNames.profileNew,
        builder: (_, _) => const ProfileEditorPage(),
      ),
      GoRoute(
        path: ':profileId/edit',
        name: RouteNames.profileEdit,
        builder: (_, state) => ProfileEditorPage(
          profileId: int.tryParse(state.pathParameters['profileId'] ?? ''),
        ),
      ),
    ],
  ),

  // Settings shell
  GoRoute(
    path: RoutePaths.settings,
    name: RouteNames.settings,
    builder: (_, _) => const SettingsPage(),
    routes: [
      GoRoute(
        path: 'voice',
        name: RouteNames.settingsVoice,
        builder: (_, _) => const VoiceSettingsPage(),
      ),
      GoRoute(
        path: 'accessibility',
        name: RouteNames.settingsAccessibility,
        builder: (_, _) => const _AccessibilitySettingsPage(),
      ),
      GoRoute(
        path: 'display',
        name: RouteNames.settingsDisplay,
        builder: (_, _) => const _PlaceholderPage(title: 'Display Settings'),
      ),
      GoRoute(
        path: 'backup',
        name: RouteNames.settingsBackup,
        builder: (_, _) => const BackupRestorePage(),
      ),
      GoRoute(
        path: 'security',
        name: RouteNames.settingsSecurity,
        builder: (_, _) => const SecuritySettingsPage(),
      ),
      GoRoute(
        path: 'about',
        name: RouteNames.settingsAbout,
        builder: (_, _) => const _AboutPage(),
      ),
    ],
  ),

  // Board editor (accessed from communication page)
  GoRoute(
    path: '/communication/boards/:boardId/edit',
    name: RouteNames.boardEditor,
    builder: (_, state) => BoardEditorPage(
      boardId: int.parse(state.pathParameters['boardId']!),
    ),
  ),

  // ARASAAC symbol library browser
  GoRoute(
    path: RoutePaths.symbolLibrary,
    name: RouteNames.symbolLibrary,
    builder: (_, state) => SymbolLibraryPage(
      boardId: int.tryParse(state.uri.queryParameters['boardId'] ?? ''),
    ),
  ),

  // Emergency overlay
  GoRoute(
    path: RoutePaths.emergency,
    name: RouteNames.emergency,
    builder: (_, _) => const EmergencyPage(),
  ),

  // Feelings / emotion board
  GoRoute(
    path: RoutePaths.feelings,
    name: RouteNames.feelings,
    builder: (_, _) => const FeelingsPage(),
  ),

  // Neurodiversity tools
  GoRoute(
    path: RoutePaths.neurodiversity,
    name: RouteNames.neurodiversity,
    builder: (_, _) => const NeurodiversityPage(),
  ),

  // Keyboard / type-to-speak mode
  GoRoute(
    path: RoutePaths.keyboardMode,
    name: RouteNames.keyboardMode,
    builder: (_, _) => const KeyboardModePage(),
  ),

  // Quick phrases management
  GoRoute(
    path: RoutePaths.quickPhrases,
    name: RouteNames.quickPhrases,
    builder: (_, _) => const QuickPhrasesPage(),
  ),

  // Visual schedules
  GoRoute(
    path: RoutePaths.schedules,
    name: RouteNames.schedules,
    builder: (_, _) => const SchedulesPage(),
  ),

  // Social stories
  GoRoute(
    path: RoutePaths.socialStories,
    name: RouteNames.socialStories,
    builder: (_, _) => const SocialStoriesPage(),
  ),

  // Analytics dashboard
  GoRoute(
    path: RoutePaths.analyticsOverview,
    name: RouteNames.analyticsOverview,
    builder: (_, _) => const AnalyticsPage(),
  ),

  // Healthcare communication boards
  GoRoute(
    path: RoutePaths.healthcare,
    name: RouteNames.healthcare,
    builder: (_, _) => const HealthcarePage(),
  ),

  // Caregiver dashboard
  GoRoute(
    path: RoutePaths.caregiverDashboard,
    name: RouteNames.caregiverDashboard,
    builder: (_, _) => const CaregiverDashboardPage(),
  ),

  // Education / vocabulary practice
  GoRoute(
    path: RoutePaths.education,
    name: RouteNames.education,
    builder: (_, _) => const EducationPage(),
  ),
];

// ── Minimal screens for unimplemented routes ───────────────────────────────

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

class _PlaceholderPage extends StatelessWidget {
  final String title;

  const _PlaceholderPage({required this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            Icon(Icons.construction_rounded,
                size: 64, color: theme.colorScheme.outlineVariant),
            Text('Coming in v1.1', style: theme.textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}

class _AccessibilitySettingsPage extends ConsumerWidget {
  const _AccessibilitySettingsPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(scanningSettingsProvider);
    final settings = settingsAsync.valueOrNull ?? const ScanningSettings();

    return Scaffold(
      appBar: AppBar(title: const Text('Accessibility')),
      body: ListView(
        children: [
          const _SectionHeader('Input Method'),
          _AccessInputTile(
            icon: Icons.touch_app_rounded,
            title: 'Direct Touch',
            subtitle: 'Tap symbols directly',
            isSelected: settings.inputMethod == InputMethod.touch,
            onSelect: () => ref
                .read(scanningSettingsProvider.notifier)
                .setInputMethod(InputMethod.touch),
          ),
          _AccessInputTile(
            icon: Icons.swap_horiz_rounded,
            title: 'Switch Scanning',
            subtitle: 'Auto-advance with timer; tap to select',
            isSelected: settings.inputMethod == InputMethod.scan,
            onSelect: () => ref
                .read(scanningSettingsProvider.notifier)
                .setInputMethod(InputMethod.scan),
          ),
          _AccessInputTile(
            icon: Icons.keyboard_rounded,
            title: 'Keyboard Navigation',
            subtitle: 'Tab and arrow keys for external keyboards',
            isSelected: settings.inputMethod == InputMethod.keyboard,
            onSelect: () => ref
                .read(scanningSettingsProvider.notifier)
                .setInputMethod(InputMethod.keyboard),
          ),
          if (settings.inputMethod == InputMethod.scan) ...[
            const _SectionHeader('Scan Settings'),
            ListTile(
              leading: const Icon(Icons.timer_rounded),
              title: const Text('Scan interval'),
              subtitle: Slider(
                value: settings.intervalMs.toDouble(),
                min: 300,
                max: 3000,
                divisions: 9,
                label:
                    '${(settings.intervalMs / 1000).toStringAsFixed(1)}s',
                onChanged: (v) => ref
                    .read(scanningSettingsProvider.notifier)
                    .setIntervalMs(v.round()),
              ),
              trailing: Text(
                '${(settings.intervalMs / 1000).toStringAsFixed(1)}s',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(
          title.toUpperCase(),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
        ),
      );
}

class _AccessInputTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onSelect;

  const _AccessInputTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: Icon(
        isSelected
            ? Icons.check_circle_rounded
            : Icons.radio_button_unchecked_rounded,
        color: isSelected ? Theme.of(context).colorScheme.primary : null,
      ),
      onTap: onSelect,
    );
  }
}

class _AboutPage extends StatelessWidget {
  const _AboutPage();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('About AltComms')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1565C0), Color(0xFF00ACC1)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.record_voice_over_rounded,
                  color: Colors.white, size: 40),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text('AltComms',
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800)),
          ),
          Center(
            child: Text('Version 1.0.0',
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.outline)),
          ),
          const SizedBox(height: 32),
          Text(
            'AltComms is a free, open-source, offline-first AAC communication app built with Flutter.',
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            'Built with care for people who communicate differently.',
            style: theme.textTheme.bodyMedium?.copyWith(
              height: 1.6,
              color: theme.colorScheme.outline,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
