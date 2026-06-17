import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/haptics.dart';
import '../../../profiles/presentation/providers/profiles_provider.dart';
import '../../../tts/data/tts_service.dart';

// ── Domain ────────────────────────────────────────────────────────────────────

class ScheduleItem {
  final String id;
  final String label;
  final String? imagePath;
  final String? emoji;
  final bool isDone;
  final String? time;

  const ScheduleItem({
    required this.id,
    required this.label,
    this.imagePath,
    this.emoji,
    this.isDone = false,
    this.time,
  });

  factory ScheduleItem.fromMap(Map<String, dynamic> m) => ScheduleItem(
        id: m['id'] as String,
        label: m['label'] as String,
        imagePath: m['imagePath'] as String?,
        emoji: m['emoji'] as String?,
        isDone: (m['isDone'] as bool?) ?? false,
        time: m['time'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'label': label,
        'imagePath': imagePath,
        'emoji': emoji,
        'isDone': isDone,
        'time': time,
      };

  ScheduleItem copyWith({bool? isDone}) => ScheduleItem(
        id: id,
        label: label,
        imagePath: imagePath,
        emoji: emoji,
        isDone: isDone ?? this.isDone,
        time: time,
      );
}

class VisualSchedule {
  final String id;
  final int profileId;
  final String name;
  final List<ScheduleItem> items;
  final DateTime createdAt;

  const VisualSchedule({
    required this.id,
    required this.profileId,
    required this.name,
    required this.items,
    required this.createdAt,
  });

  factory VisualSchedule.fromMap(Map<String, dynamic> m) => VisualSchedule(
        id: m['id'] as String,
        profileId: m['profileId'] as int,
        name: m['name'] as String,
        items: (m['items'] as List<dynamic>)
            .map((i) => ScheduleItem.fromMap(i as Map<String, dynamic>))
            .toList(),
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['createdAt'] as int),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'profileId': profileId,
        'name': name,
        'items': items.map((i) => i.toMap()).toList(),
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  VisualSchedule copyWith({List<ScheduleItem>? items}) => VisualSchedule(
        id: id,
        profileId: profileId,
        name: name,
        items: items ?? this.items,
        createdAt: createdAt,
      );
}

// ── Repo (SharedPreferences) ──────────────────────────────────────────────────

class _SchedulesRepo {
  static const _key = 'visual_schedules_v1';

  Future<List<VisualSchedule>> getByProfile(int profileId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return _defaults(profileId);
    final list = jsonDecode(raw) as List<dynamic>;
    final stored = list
        .map((m) => VisualSchedule.fromMap(m as Map<String, dynamic>))
        .where((s) => s.profileId == profileId)
        .toList();
    return stored.isEmpty ? _defaults(profileId) : stored;
  }

  Future<void> saveAll(List<VisualSchedule> schedules, int profileId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    List<VisualSchedule> all = [];
    if (raw != null) {
      final list = jsonDecode(raw) as List<dynamic>;
      all = list
          .map((m) => VisualSchedule.fromMap(m as Map<String, dynamic>))
          .where((s) => s.profileId != profileId)
          .toList();
    }
    all.addAll(schedules);
    await prefs.setString(_key, jsonEncode(all.map((s) => s.toMap()).toList()));
  }

  List<VisualSchedule> _defaults(int profileId) => [
        VisualSchedule(
          id: 'morning_routine',
          profileId: profileId,
          name: 'Morning Routine',
          createdAt: DateTime(2024, 1, 1),
          items: const [
            ScheduleItem(id: '1', label: 'Wake up', emoji: '☀️', time: '7:00'),
            ScheduleItem(id: '2', label: 'Brush teeth', emoji: '🪥', time: '7:10'),
            ScheduleItem(id: '3', label: 'Get dressed', emoji: '👕', time: '7:20'),
            ScheduleItem(id: '4', label: 'Eat breakfast', emoji: '🥣', time: '7:30'),
            ScheduleItem(id: '5', label: 'Pack bag', emoji: '🎒', time: '7:50'),
            ScheduleItem(id: '6', label: 'Go to school', emoji: '🚌', time: '8:00'),
          ],
        ),
        VisualSchedule(
          id: 'school_day',
          profileId: profileId,
          name: 'School Day',
          createdAt: DateTime(2024, 1, 2),
          items: const [
            ScheduleItem(id: '1', label: 'Arrive at school', emoji: '🏫'),
            ScheduleItem(id: '2', label: 'Morning lesson', emoji: '📚'),
            ScheduleItem(id: '3', label: 'Morning break', emoji: '⏰'),
            ScheduleItem(id: '4', label: 'Lunch', emoji: '🍱'),
            ScheduleItem(id: '5', label: 'Afternoon lesson', emoji: '✏️'),
            ScheduleItem(id: '6', label: 'Home time', emoji: '🏠'),
          ],
        ),
      ];
}

// ── Notifier ──────────────────────────────────────────────────────────────────

final schedulesProvider =
    AsyncNotifierProvider<_SchedulesNotifier, List<VisualSchedule>>(
  _SchedulesNotifier.new,
);

class _SchedulesNotifier extends AsyncNotifier<List<VisualSchedule>> {
  final _repo = _SchedulesRepo();

  @override
  Future<List<VisualSchedule>> build() async {
    final profile = ref.watch(activeProfileProvider).valueOrNull;
    if (profile == null) return [];
    return _repo.getByProfile(profile.id);
  }

  Future<void> toggleItem(String scheduleId, String itemId) async {
    final current = state.valueOrNull;
    if (current == null) return;

    final updated = current.map((s) {
      if (s.id != scheduleId) return s;
      final items = s.items.map((item) {
        if (item.id != itemId) return item;
        return item.copyWith(isDone: !item.isDone);
      }).toList();
      return s.copyWith(items: items);
    }).toList();

    state = AsyncData(updated);
    final profile = ref.read(activeProfileProvider).valueOrNull;
    if (profile != null) await _repo.saveAll(updated, profile.id);
  }

  Future<void> resetSchedule(String scheduleId) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final updated = current.map((s) {
      if (s.id != scheduleId) return s;
      return s.copyWith(
          items: s.items.map((i) => i.copyWith(isDone: false)).toList());
    }).toList();
    state = AsyncData(updated);
    final profile = ref.read(activeProfileProvider).valueOrNull;
    if (profile != null) await _repo.saveAll(updated, profile.id);
  }

  Future<void> add(VisualSchedule schedule) async {
    final current = state.valueOrNull ?? [];
    final updated = [...current, schedule];
    state = AsyncData(updated);
    final profile = ref.read(activeProfileProvider).valueOrNull;
    if (profile != null) await _repo.saveAll(updated, profile.id);
  }

  Future<void> addItem(String scheduleId, ScheduleItem item) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final updated = current.map((s) {
      if (s.id != scheduleId) return s;
      return s.copyWith(items: [...s.items, item]);
    }).toList();
    state = AsyncData(updated);
    final profile = ref.read(activeProfileProvider).valueOrNull;
    if (profile != null) await _repo.saveAll(updated, profile.id);
  }

  Future<void> delete(String scheduleId) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final updated = current.where((s) => s.id != scheduleId).toList();
    state = AsyncData(updated);
    final profile = ref.read(activeProfileProvider).valueOrNull;
    if (profile != null) await _repo.saveAll(updated, profile.id);
  }
}

// ── Shared emoji picker row ───────────────────────────────────────────────────

const _kPickerEmojis = ['☀️', '🌙', '🏫', '🏠', '🍽️', '🎮', '📚', '💪'];

class _EmojiPickerRow extends StatelessWidget {
  final String? selected;
  final ValueChanged<String> onSelect;

  const _EmojiPickerRow({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: _kPickerEmojis.map((e) {
        final isSelected = e == selected;
        return GestureDetector(
          onTap: () => onSelect(e),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: isSelected
                  ? theme.colorScheme.primaryContainer
                  : theme.colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isSelected
                    ? theme.colorScheme.primary
                    : Colors.transparent,
                width: 2,
              ),
            ),
            child: Text(e, style: const TextStyle(fontSize: 22)),
          ),
        );
      }).toList(),
    );
  }
}

// ── Page ──────────────────────────────────────────────────────────────────────

class SchedulesPage extends ConsumerWidget {
  const SchedulesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedulesAsync = ref.watch(schedulesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My Schedule')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'New Schedule',
        onPressed: () => _showNewScheduleDialog(context, ref),
        child: const Icon(Icons.add_rounded),
      ),
      body: schedulesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (schedules) => ListView.builder(
          padding: const EdgeInsets.all(AppSpacing.base),
          itemCount: schedules.length,
          itemBuilder: (context, i) => _ScheduleCard(schedule: schedules[i]),
        ),
      ),
    );
  }

  Future<void> _showNewScheduleDialog(
      BuildContext context, WidgetRef ref) async {
    final nameController = TextEditingController();
    String? selectedEmoji;
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('New Schedule'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 16,
              children: [
                TextFormField(
                  controller: nameController,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Schedule name',
                    hintText: 'e.g. Bedtime Routine',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Name is required' : null,
                  onChanged: (_) => setState(() {}),
                ),
                const Text('Choose an emoji (optional)'),
                _EmojiPickerRow(
                  selected: selectedEmoji,
                  onSelect: (e) => setState(() => selectedEmoji = e),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: nameController.text.trim().isEmpty
                  ? null
                  : () {
                      if (formKey.currentState?.validate() != true) return;
                      final profile =
                          ref.read(activeProfileProvider).valueOrNull;
                      if (profile == null) return;
                      final newSchedule = VisualSchedule(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        profileId: profile.id,
                        name: nameController.text.trim(),
                        items: const [],
                        createdAt: DateTime.now(),
                      );
                      ref
                          .read(schedulesProvider.notifier)
                          .add(newSchedule);
                      Navigator.pop(ctx);
                    },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    nameController.dispose();
  }
}

class _ScheduleCard extends ConsumerWidget {
  final VisualSchedule schedule;
  const _ScheduleCard({required this.schedule});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final done = schedule.items.where((i) => i.isDone).length;
    final total = schedule.items.length;
    final progress = total == 0 ? 0.0 : done / total;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    schedule.name,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                TextButton(
                  onPressed: () => ref
                      .read(schedulesProvider.notifier)
                      .resetSchedule(schedule.id),
                  child: const Text('Reset'),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_rounded),
                  color: theme.colorScheme.error,
                  tooltip: 'Delete schedule',
                  onPressed: () =>
                      _confirmDelete(context, ref, schedule.id, schedule.name),
                ),
              ],
            ),
            LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
            ),
            Text(
              '$done of $total done',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            ...schedule.items.map(
              (item) => _ScheduleItemTile(
                item: item,
                onToggle: () => ref
                    .read(schedulesProvider.notifier)
                    .toggleItem(schedule.id, item.id),
              ),
            ),
            // Add item tile
            _AddItemTile(scheduleId: schedule.id),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    String scheduleId,
    String scheduleName,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Schedule'),
        content: Text('Delete "$scheduleName"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      ref.read(schedulesProvider.notifier).delete(scheduleId);
    }
  }
}

// ── Add Item tile ─────────────────────────────────────────────────────────────

class _AddItemTile extends ConsumerWidget {
  final String scheduleId;
  const _AddItemTile({required this.scheduleId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: () => _showAddItemDialog(context, ref),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: theme.colorScheme.outlineVariant,
            style: BorderStyle.solid,
          ),
        ),
        child: Row(
          spacing: 12,
          children: [
            Icon(Icons.add_rounded, color: theme.colorScheme.primary),
            Text(
              'Add item',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddItemDialog(BuildContext context, WidgetRef ref) async {
    final labelController = TextEditingController();
    final timeController = TextEditingController();
    String? selectedEmoji;
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Add Item'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 16,
              children: [
                TextFormField(
                  controller: labelController,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Item label',
                    hintText: 'e.g. Brush teeth',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Label is required' : null,
                  onChanged: (_) => setState(() {}),
                ),
                const Text('Choose an emoji (optional)'),
                _EmojiPickerRow(
                  selected: selectedEmoji,
                  onSelect: (e) => setState(() => selectedEmoji = e),
                ),
                TextFormField(
                  controller: timeController,
                  decoration: const InputDecoration(
                    labelText: 'Time (optional)',
                    hintText: 'HH:MM',
                  ),
                  keyboardType: TextInputType.datetime,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: labelController.text.trim().isEmpty
                  ? null
                  : () {
                      if (formKey.currentState?.validate() != true) return;
                      final time = timeController.text.trim();
                      final newItem = ScheduleItem(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        label: labelController.text.trim(),
                        emoji: selectedEmoji,
                        time: time.isEmpty ? null : time,
                      );
                      ref
                          .read(schedulesProvider.notifier)
                          .addItem(scheduleId, newItem);
                      Navigator.pop(ctx);
                    },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );

    labelController.dispose();
    timeController.dispose();
  }
}

// ── Schedule item tile ────────────────────────────────────────────────────────

class _ScheduleItemTile extends StatelessWidget {
  final ScheduleItem item;
  final VoidCallback onToggle;
  const _ScheduleItemTile({required this.item, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: '${item.isDone ? "Completed" : "Not done"}: ${item.label}',
      child: GestureDetector(
        onTap: () async {
          await AltHaptics.selectionClick();
          onToggle();
          if (!item.isDone) {
            await TtsService.instance.speak(item.label);
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(vertical: 3),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: item.isDone
                ? const Color(0xFF2E7D32).withAlpha(0x1A)
                : theme.colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: item.isDone
                  ? const Color(0xFF2E7D32)
                  : theme.colorScheme.outlineVariant,
              width: item.isDone ? 2 : 1,
            ),
          ),
          child: Row(
            spacing: 12,
            children: [
              if (item.emoji != null)
                Text(item.emoji!, style: const TextStyle(fontSize: 24))
              else
                Icon(Icons.check_box_outline_blank_rounded,
                    color: theme.colorScheme.onSurfaceVariant),
              Expanded(
                child: Text(
                  item.label,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    decoration: item.isDone ? TextDecoration.lineThrough : null,
                    color: item.isDone
                        ? theme.colorScheme.onSurface.withAlpha(0x99)
                        : null,
                  ),
                ),
              ),
              if (item.time != null)
                Text(
                  item.time!,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                ),
              Icon(
                item.isDone
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: item.isDone
                    ? const Color(0xFF2E7D32)
                    : theme.colorScheme.outlineVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
