abstract final class RouteNames {
  static const splash = 'splash';
  static const onboarding = 'onboarding';

  static const profileSelection = 'profile-selection';
  static const profileNew = 'profile-new';
  static const profileEdit = 'profile-edit';

  static const communication = 'communication';
  static const boardEditor = 'board-editor';
  static const symbolEditor = 'symbol-editor';

  static const quickPhrases = 'quick-phrases';
  static const schedules = 'schedules';
  static const scheduleEditor = 'schedule-editor';
  static const socialStories = 'social-stories';
  static const analyticsOverview = 'analytics-overview';
  static const emergency = 'emergency';
  static const feelings = 'feelings';
  static const neurodiversity = 'neurodiversity';
  static const keyboardMode = 'keyboard-mode';
  static const healthcare = 'healthcare';
  static const caregiverDashboard = 'caregiver-dashboard';
  static const symbolLibrary = 'symbol-library';
  static const education = 'education';

  static const settings = 'settings';
  static const settingsVoice = 'settings-voice';
  static const settingsAccessibility = 'settings-accessibility';
  static const settingsDisplay = 'settings-display';
  static const settingsProfiles = 'settings-profiles';
  static const settingsBackup = 'settings-backup';
  static const settingsSecurity = 'settings-security';
  static const settingsAbout = 'settings-about';
}

abstract final class RoutePaths {
  static const splash = '/';
  static const onboarding = '/onboarding';

  static const profileSelection = '/profiles';
  static const profileNew = '/profiles/new';
  static const profileEdit = '/profiles/:profileId/edit';

  static const communication = '/communication';
  static const boardEditor = '/communication/boards/:boardId/edit';
  static const symbolEditor = '/communication/boards/:boardId/symbols/:symbolId/edit';

  static const quickPhrases = '/quick-phrases';
  static const schedules = '/schedules';
  static const scheduleEditor = '/schedules/:scheduleId/edit';
  static const socialStories = '/social-stories';
  static const analyticsOverview = '/analytics';
  static const emergency = '/emergency';
  static const feelings = '/feelings';
  static const neurodiversity = '/neurodiversity';
  static const keyboardMode = '/keyboard-mode';
  static const healthcare = '/healthcare';
  static const caregiverDashboard = '/caregiver';
  static const symbolLibrary = '/symbol-library';
  static const education = '/education';

  static const settings = '/settings';
  static const settingsVoice = '/settings/voice';
  static const settingsAccessibility = '/settings/accessibility';
  static const settingsDisplay = '/settings/display';
  static const settingsProfiles = '/settings/profiles';
  static const settingsBackup = '/settings/backup';
  static const settingsSecurity = '/settings/security';
  static const settingsAbout = '/settings/about';
}
