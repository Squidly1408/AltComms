import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../profiles/presentation/providers/profiles_provider.dart';

// ── Providers ────────────────────────────────────────────────────────────────

final _symbolFrequencyProvider = FutureProvider<Map<String, int>>((ref) async {
  final profile = ref.watch(activeProfileProvider).valueOrNull;
  if (profile == null) return {};
  return AppDatabase.instance.events.getSymbolFrequency(profile.id);
});

final _dailyUsageProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final profile = ref.watch(activeProfileProvider).valueOrNull;
  if (profile == null) return [];
  final now = DateTime.now();
  final cutoff = now.subtract(const Duration(days: 7));
  final events = await AppDatabase.instance.events.getByProfile(
    profile.id,
    from: cutoff,
  );

  final byDay = <String, int>{};
  for (final e in events) {
    final d = e.timestamp;
    final key = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    byDay[key] = (byDay[key] ?? 0) + 1;
  }

  return List.generate(7, (i) {
    final d = now.subtract(Duration(days: 6 - i));
    final key = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    return {'date': key, 'count': byDay[key] ?? 0, 'dayLabel': _dayLabel(d)};
  });
});

String _dayLabel(DateTime d) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return days[d.weekday - 1];
}

// ── Page ─────────────────────────────────────────────────────────────────────

class AnalyticsPage extends ConsumerWidget {
  const AnalyticsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(activeProfileProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Usage Analytics')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.base),
        children: [
          // Summary cards
          _SummaryCards(profileId: profile?.id),
          const SizedBox(height: 20),

          // Daily usage bar chart
          _SectionHeader(title: 'Last 7 Days', icon: Icons.bar_chart_rounded),
          const SizedBox(height: 12),
          _DailyUsageChart(),
          const SizedBox(height: 24),

          // Top symbols
          _SectionHeader(title: 'Most Used Symbols', icon: Icons.star_rounded),
          const SizedBox(height: 12),
          _TopSymbolsChart(),
          const SizedBox(height: 24),

          // Communication independence note
          _InsightCard(
            icon: Icons.trending_up_rounded,
            color: const Color(0xFF2E7D32),
            title: 'Communication growth',
            body: 'Track vocabulary used over time to measure independence.',
          ),
        ],
      ),
    );
  }
}

// ── Summary cards ────────────────────────────────────────────────────────────

class _SummaryCards extends ConsumerWidget {
  final int? profileId;
  const _SummaryCards({this.profileId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dailyAsync = ref.watch(_dailyUsageProvider);

    final totalThisWeek = dailyAsync.valueOrNull
            ?.fold<int>(0, (sum, d) => sum + (d['count'] as int)) ??
        0;

    return Row(
      spacing: 12,
      children: [
        Expanded(
          child: _StatCard(
            label: 'This week',
            value: '$totalThisWeek',
            icon: Icons.chat_rounded,
            color: AppColors.brandPrimary,
          ),
        ),
        Expanded(
          child: _StatCard(
            label: 'Today',
            value: '${dailyAsync.valueOrNull?.last['count'] ?? 0}',
            icon: Icons.today_rounded,
            color: const Color(0xFF2E7D32),
          ),
        ),
        Expanded(
          child: _StatCard(
            label: 'Symbols used',
            value: '—',
            icon: Icons.grid_view_rounded,
            color: const Color(0xFF6A1B9A),
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withAlpha(0x1A),
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: color.withAlpha(0x33)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Icon(icon, color: color, size: 22),
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Daily usage bar chart ────────────────────────────────────────────────────

class _DailyUsageChart extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_dailyUsageProvider);
    final theme = Theme.of(context);

    return Container(
      height: 200,
      padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      child: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (days) {
          final maxY = days
              .map((d) => (d['count'] as int).toDouble())
              .fold<double>(1, (m, v) => v > m ? v : m);

          return BarChart(
            BarChartData(
              maxY: maxY * 1.2,
              barTouchData: BarTouchData(enabled: true),
              titlesData: FlTitlesData(
                leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      final i = value.toInt();
                      if (i < 0 || i >= days.length) return const SizedBox.shrink();
                      return Text(
                        days[i]['dayLabel'] as String,
                        style: const TextStyle(fontSize: 11),
                      );
                    },
                  ),
                ),
              ),
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
              barGroups: days.asMap().entries.map((e) {
                final count = (e.value['count'] as int).toDouble();
                return BarChartGroupData(
                  x: e.key,
                  barRods: [
                    BarChartRodData(
                      toY: count == 0 ? 0.2 : count,
                      color: AppColors.brandPrimary,
                      width: 20,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(6),
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          );
        },
      ),
    );
  }
}

// ── Top symbols horizontal bar list ──────────────────────────────────────────

class _TopSymbolsChart extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_symbolFrequencyProvider);
    final theme = Theme.of(context);

    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (freqMap) {
        if (freqMap.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'No symbol usage data yet. Start communicating!',
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.outline),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        // Sort descending and take top 10
        final entries = freqMap.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final top = entries.take(10).toList();
        final maxCount = top.first.value;

        return Column(
          children: top.map((e) {
            final fraction = e.value / maxCount;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                spacing: 8,
                children: [
                  SizedBox(
                    width: 80,
                    child: Text(
                      e.key,
                      style: theme.textTheme.labelMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: fraction,
                        minHeight: 18,
                        backgroundColor:
                            theme.colorScheme.surfaceContainerHigh,
                        color: AppColors.brandPrimary,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 32,
                    child: Text(
                      '${e.value}',
                      style: theme.textTheme.labelMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

// ── Helpers ──────────────────────────────────────────────────────────────────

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

class _InsightCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String body;

  const _InsightCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withAlpha(0x1A),
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: color.withAlpha(0x33)),
      ),
      child: Row(
        spacing: 12,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                Text(body, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
