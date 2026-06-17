import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../profiles/domain/entities/profile.dart';
import '../../../profiles/presentation/providers/profiles_provider.dart';
import '../providers/goals_provider.dart';

/// Caregiver / parent dashboard — usage overview, vocabulary growth,
/// goal tracking. Read-only analytics view with guidance for SLPs.
class CaregiverDashboardPage extends ConsumerWidget {
  const CaregiverDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(activeProfileProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Caregiver Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_rounded),
            tooltip: 'Export report',
            onPressed: () => _showExportDialog(context),
          ),
        ],
      ),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (profile) => profile == null
            ? const Center(child: Text('No active profile'))
            : _DashboardBody(profile: profile),
      ),
    );
  }

  void _showExportDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Export Report'),
        content: const Text(
          'PDF report export will be available in a future update. '
          'Data includes vocabulary growth, communication frequency, '
          'and goal progress.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

class _DashboardBody extends ConsumerWidget {
  final Profile profile;
  const _DashboardBody({required this.profile});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.base),
      children: [
        _ProfileSummaryCard(profile: profile),
        const SizedBox(height: 20),
        const _SectionHeader(
          title: 'Communication Goals',
          icon: Icons.flag_rounded,
        ),
        const SizedBox(height: 12),
        _GoalsPanel(profileId: profile.id),
        const SizedBox(height: 20),
        const _SectionHeader(
          title: 'Vocabulary Growth',
          icon: Icons.trending_up_rounded,
        ),
        const SizedBox(height: 12),
        _VocabularyPanel(profileId: profile.id),
        const SizedBox(height: 20),
        const _SectionHeader(
          title: 'Recent Activity',
          icon: Icons.history_rounded,
        ),
        const SizedBox(height: 12),
        _RecentActivityPanel(profileId: profile.id),
        const SizedBox(height: 20),
        _GuidanceCard(),
      ],
    );
  }
}

// ── Profile summary ───────────────────────────────────────────────────────────

class _ProfileSummaryCard extends StatelessWidget {
  final Profile profile;
  const _ProfileSummaryCard({required this.profile});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primaryContainer,
            theme.colorScheme.secondaryContainer,
          ],
        ),
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      child: Row(
        spacing: 16,
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: theme.colorScheme.primary,
            backgroundImage: profile.avatarPath != null &&
                    File(profile.avatarPath!).existsSync()
                ? FileImage(File(profile.avatarPath!))
                : null,
            child: profile.avatarPath != null &&
                    File(profile.avatarPath!).existsSync()
                ? null
                : Text(
                    profile.name.characters.firstOrNull?.toUpperCase() ?? '?',
                    style: TextStyle(
                      color: theme.colorScheme.onPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  profile.name,
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                Text(
                  profile.type.name.toUpperCase(),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    letterSpacing: 1,
                  ),
                ),
                Text(
                  'Language: ${profile.displayLanguage}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Goals panel ───────────────────────────────────────────────────────────────

class _GoalsPanel extends ConsumerStatefulWidget {
  final int profileId;
  const _GoalsPanel({required this.profileId});

  @override
  ConsumerState<_GoalsPanel> createState() => _GoalsPanelState();
}

class _GoalsPanelState extends ConsumerState<_GoalsPanel> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(goalsProvider.notifier).load(widget.profileId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final goalsAsync = ref.watch(goalsProvider);

    return goalsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Text('Error: $e'),
      data: (goals) {
        if (goals.isEmpty) {
          return _EmptyGoals(
            onAdd: () => _showAddGoalDialog(context),
          );
        }
        return Column(
          children: [
            ...goals.map((g) => _GoalTile(goal: g, ref: ref)),
            const SizedBox(height: 8),
            FilledButton.tonal(
              onPressed: () => _showAddGoalDialog(context),
              child: const Text('Add Goal'),
            ),
          ],
        );
      },
    );
  }

  void _showAddGoalDialog(BuildContext context) {
    final titleCtrl = TextEditingController();
    int target = 10;
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('New Goal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Goal description',
                  hintText: 'e.g. Use 5 different symbols daily',
                ),
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text('Target: '),
                  Expanded(
                    child: Slider(
                      value: target.toDouble(),
                      min: 1,
                      max: 50,
                      divisions: 49,
                      label: '$target',
                      onChanged: (v) =>
                          setDialogState(() => target = v.round()),
                    ),
                  ),
                  Text('$target'),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                await ref.read(goalsProvider.notifier).add(
                      title: titleCtrl.text.trim(),
                      target: target,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyGoals extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyGoals({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Icon(Icons.flag_outlined,
                size: 48, color: theme.colorScheme.outlineVariant),
            Text(
              'No goals yet',
              style: theme.textTheme.titleMedium
                  ?.copyWith(color: theme.colorScheme.outline),
            ),
            FilledButton.tonal(
              onPressed: onAdd,
              child: const Text('Add First Goal'),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalTile extends StatelessWidget {
  final GoalRow goal;
  final WidgetRef ref;
  const _GoalTile({required this.goal, required this.ref});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress =
        goal.target > 0 ? (goal.current / goal.target).clamp(0.0, 1.0) : 0.0;
    final color = goal.isDone
        ? const Color(0xFF2E7D32)
        : progress >= 0.5
            ? const Color(0xFFF9A825)
            : theme.colorScheme.primary;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    goal.title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      decoration:
                          goal.isDone ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
                if (goal.isDone)
                  Icon(Icons.check_circle_rounded, color: color, size: 20)
                else
                  PopupMenuButton<String>(
                    onSelected: (v) async {
                      if (v == 'delete') {
                        await ref
                            .read(goalsProvider.notifier)
                            .delete(goal.id!);
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                          value: 'delete', child: Text('Delete goal')),
                    ],
                  ),
              ],
            ),
            LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
              backgroundColor: theme.colorScheme.surfaceContainerHigh,
              color: color,
            ),
            Row(
              children: [
                Text(
                  '${goal.current} / ${goal.target}',
                  style: theme.textTheme.labelSmall?.copyWith(color: color),
                ),
                const Spacer(),
                if (!goal.isDone) ...[
                  IconButton.filledTonal(
                    onPressed: goal.current > 0
                        ? () => ref
                            .read(goalsProvider.notifier)
                            .decrement(goal.id!)
                        : null,
                    icon: const Icon(Icons.remove_rounded),
                    iconSize: 16,
                    constraints:
                        const BoxConstraints(minWidth: 32, minHeight: 32),
                    padding: EdgeInsets.zero,
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: () =>
                        ref.read(goalsProvider.notifier).increment(goal.id!),
                    icon: const Icon(Icons.add_rounded),
                    iconSize: 16,
                    constraints:
                        const BoxConstraints(minWidth: 32, minHeight: 32),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Vocabulary panel ──────────────────────────────────────────────────────────

class _VocabularyPanel extends ConsumerWidget {
  final int profileId;
  const _VocabularyPanel({required this.profileId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return FutureBuilder<int>(
      future: AppDatabase.instance.symbols.getMostUsed(profileId, limit: 999)
          .then((list) => list.length),
      builder: (context, snap) {
        final count = snap.data ?? 0;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          ),
          child: Row(
            spacing: 16,
            children: [
              Icon(
                Icons.library_books_rounded,
                size: 40,
                color: theme.colorScheme.primary,
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    '$count',
                    style: theme.textTheme.displaySmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    'Symbols used so far',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Recent activity ───────────────────────────────────────────────────────────

class _RecentActivityPanel extends ConsumerWidget {
  final int profileId;
  const _RecentActivityPanel({required this.profileId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return FutureBuilder(
      future: AppDatabase.instance.events.getByProfile(profileId, limit: 8),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final events = snap.data!;
        if (events.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'No activity yet.',
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.outline),
              ),
            ),
          );
        }
        return Column(
          children: events.map((e) {
            return ListTile(
              dense: true,
              leading: Icon(_iconForEvent(e.eventType),
                  size: 20, color: theme.colorScheme.primary),
              title: Text(e.eventType.replaceAll('_', ' ').toUpperCase(),
                  style: theme.textTheme.labelMedium),
              trailing: Text(
                _formatTime(e.timestamp),
                style: theme.textTheme.labelSmall
                    ?.copyWith(color: theme.colorScheme.outline),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  IconData _iconForEvent(String type) {
    switch (type) {
      case 'symbol_tap':
        return Icons.touch_app_rounded;
      case 'phrase_speech':
        return Icons.volume_up_rounded;
      case 'board_navigate':
        return Icons.navigate_next_rounded;
      default:
        return Icons.circle_rounded;
    }
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

// ── SLP guidance card ─────────────────────────────────────────────────────────

class _GuidanceCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Row(
            spacing: 8,
            children: [
              Icon(Icons.school_rounded,
                  color: theme.colorScheme.onTertiaryContainer),
              Text(
                'SLP / Therapist Tips',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onTertiaryContainer,
                ),
              ),
            ],
          ),
          Text(
            '• Model AAC use alongside the user\n'
            '• Celebrate all communication attempts\n'
            '• Expand vocabulary around their interests\n'
            '• Share board edits with the school team\n'
            '• Use the analytics to guide therapy goals',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onTertiaryContainer,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  const _SectionHeader({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      spacing: 8,
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.primary),
        Text(
          title,
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
