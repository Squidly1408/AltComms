import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../providers/profiles_provider.dart';
import '../widgets/profile_card.dart';
import '../../../../shared/presentation/widgets/empty_state.dart';
import '../../../../shared/presentation/widgets/error_view.dart';
import '../../../../shared/presentation/widgets/loading_indicator.dart';

class ProfileSelectionPage extends ConsumerWidget {
  const ProfileSelectionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profilesAsync = ref.watch(profileListProvider);
    final activeAsync = ref.watch(activeProfileProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Profile'),
        automaticallyImplyLeading: false,
      ),
      body: profilesAsync.when(
        loading: () => const AltLoadingIndicator(message: 'Loading profiles…'),
        error: (e, _) => AltErrorView(
          message: e.toString(),
          onRetry: () => ref.read(profileListProvider.notifier).load(),
        ),
        data: (profiles) {
          if (profiles.isEmpty) {
            return AltEmptyState(
              icon: Icons.person_add_rounded,
              title: 'No profiles yet',
              subtitle: 'Create a profile to get started.',
              action: FilledButton.icon(
                onPressed: () => context.pushNamed(RouteNames.profileNew),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Create Profile'),
              ),
            );
          }

          final activeId = activeAsync.valueOrNull?.id;

          return Column(
            children: [
              Expanded(
                child: Padding(
                  padding: AppInsets.page,
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 200,
                      crossAxisSpacing: AppSpacing.base,
                      mainAxisSpacing: AppSpacing.base,
                    ),
                    itemCount: profiles.length,
                    itemBuilder: (context, i) {
                      final profile = profiles[i];
                      return ProfileCard(
                        profile: profile,
                        isActive: profile.id == activeId,
                        onTap: () async {
                          await ref
                              .read(activeProfileProvider.notifier)
                              .switchTo(profile.id);
                          if (context.mounted) {
                            context.goNamed(RouteNames.communication);
                          }
                        },
                        onEdit: () => context.pushNamed(
                          RouteNames.profileEdit,
                          pathParameters: {
                            'profileId': profile.id.toString(),
                          },
                        ),
                      );
                    },
                  ),
                ),
              ),

              Padding(
                padding: AppInsets.base,
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: () => context.pushNamed(RouteNames.profileNew),
                    icon: const Icon(Icons.person_add_rounded),
                    label: const Text('Add New Profile'),
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.only(
                    left: 16, right: 16, bottom: 24),
                child: Text(
                  'Tap a profile to start communicating',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
