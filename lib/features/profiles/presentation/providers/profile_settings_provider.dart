import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/profile.dart';
import 'profiles_provider.dart';

/// Exposes the active profile's [ProfileSettings] — used by the symbol grid,
/// board editor, and any widget that adapts to per-profile appearance.
final profileSettingsProvider = Provider<ProfileSettings>((ref) {
  final profile = ref.watch(activeProfileProvider).valueOrNull;
  return profile?.settings ?? ProfileSettings.defaults;
});
