import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/haptics.dart';
import '../../../tts/data/tts_service.dart';
import '../../domain/entities/quick_phrase.dart';
import '../providers/quick_phrases_provider.dart';

class QuickPhrasesPage extends ConsumerWidget {
  const QuickPhrasesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phrasesAsync = ref.watch(quickPhrasesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quick Phrases'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: 'Add phrase',
            onPressed: () => _showAddDialog(context, ref),
          ),
        ],
      ),
      body: phrasesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (phrases) => phrases.isEmpty
            ? _EmptyState(onAdd: () => _showAddDialog(context, ref))
            : _PhraseList(phrases: phrases),
      ),
    );
  }

  void _showAddDialog(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (_) => _PhraseDialog(
        onSave: (text, category, isEmergency) async {
          await ref.read(quickPhrasesProvider.notifier).add(
                text: text,
                category: category,
                isEmergency: isEmergency,
              );
        },
      ),
    );
  }
}

// ── Phrase list ──────────────────────────────────────────────────────────────

class _PhraseList extends ConsumerWidget {
  final List<QuickPhrase> phrases;
  const _PhraseList({required this.phrases});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    // Group by category
    final grouped = <String, List<QuickPhrase>>{};
    for (final p in phrases) {
      final rawCat = p.isEmergency ? 'emergency' : p.category;
      final cat = rawCat[0].toUpperCase() + rawCat.substring(1);
      grouped.putIfAbsent(cat, () => []).add(p);
    }

    return ListView(
      children: grouped.entries.map((entry) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Row(
                children: [
                  if (entry.key == 'Emergency')
                    Icon(Icons.warning_rounded,
                        size: 16, color: theme.colorScheme.error),
                  if (entry.key == 'Emergency') const SizedBox(width: 6),
                  Text(
                    entry.key,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: entry.key == 'Emergency'
                          ? theme.colorScheme.error
                          : theme.colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            ...entry.value.map(
              (p) => _PhraseListTile(phrase: p),
            ),
          ],
        );
      }).toList(),
    );
  }
}

class _PhraseListTile extends ConsumerWidget {
  final QuickPhrase phrase;
  const _PhraseListTile({required this.phrase});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return ListTile(
      leading: Icon(
        phrase.isEmergency
            ? Icons.warning_rounded
            : Icons.chat_bubble_outline_rounded,
        color: phrase.isEmergency
            ? theme.colorScheme.error
            : theme.colorScheme.primary,
      ),
      title: Text(
        phrase.text,
        style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: phrase.category != 'general'
          ? Text(phrase.category, style: theme.textTheme.bodySmall)
          : null,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.volume_up_rounded),
            tooltip: 'Speak',
            onPressed: () async {
              await AltHaptics.medium();
              await TtsService.instance.speak(phrase.text);
            },
          ),
          PopupMenuButton<_PhraseAction>(
            onSelected: (action) async {
              switch (action) {
                case _PhraseAction.edit:
                  if (context.mounted) {
                    _showEditDialog(context, ref, phrase);
                  }
                case _PhraseAction.toggleEmergency:
                  await ref.read(quickPhrasesProvider.notifier).save(
                        phrase.copyWith(isEmergency: !phrase.isEmergency),
                      );
                case _PhraseAction.delete:
                  final confirmed = await _confirmDelete(context, phrase.text);
                  if (confirmed && context.mounted) {
                    await ref
                        .read(quickPhrasesProvider.notifier)
                        .delete(phrase.id);
                  }
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: _PhraseAction.edit,
                child: ListTile(
                  leading: Icon(Icons.edit_rounded),
                  title: Text('Edit'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: _PhraseAction.toggleEmergency,
                child: ListTile(
                  leading: Icon(phrase.isEmergency
                      ? Icons.remove_circle_outline_rounded
                      : Icons.warning_rounded),
                  title: Text(phrase.isEmergency
                      ? 'Remove from emergency'
                      : 'Mark as emergency'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: _PhraseAction.delete,
                child: ListTile(
                  leading: Icon(Icons.delete_rounded),
                  title: Text('Delete'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showEditDialog(BuildContext context, WidgetRef ref, QuickPhrase phrase) {
    showDialog<void>(
      context: context,
      builder: (_) => _PhraseDialog(
        initialText: phrase.text,
        initialCategory: phrase.category,
        initialIsEmergency: phrase.isEmergency,
        onSave: (text, category, isEmergency) async {
          await ref.read(quickPhrasesProvider.notifier).save(
                phrase.copyWith(
                  text: text,
                  category: category,
                  isEmergency: isEmergency,
                ),
              );
        },
      ),
    );
  }

  Future<bool> _confirmDelete(BuildContext context, String text) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete phrase?'),
        content: Text('"$text" will be permanently deleted.'),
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
    return result ?? false;
  }
}

enum _PhraseAction { edit, toggleEmergency, delete }

// ── Add / edit dialog ────────────────────────────────────────────────────────

class _PhraseDialog extends StatefulWidget {
  final String? initialText;
  final String? initialCategory;
  final bool initialIsEmergency;
  final Future<void> Function(String text, String category, bool isEmergency)
      onSave;

  const _PhraseDialog({
    this.initialText,
    this.initialCategory,
    this.initialIsEmergency = false,
    required this.onSave,
  });

  @override
  State<_PhraseDialog> createState() => _PhraseDialogState();
}

class _PhraseDialogState extends State<_PhraseDialog> {
  late final TextEditingController _textController;
  late final TextEditingController _categoryController;
  late bool _isEmergency;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.initialText ?? '');
    _categoryController =
        TextEditingController(text: widget.initialCategory ?? '');
    _isEmergency = widget.initialIsEmergency;
  }

  @override
  void dispose() {
    _textController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    final category = _categoryController.text.trim();
    setState(() => _saving = true);
    await widget.onSave(
      text,
      category.isEmpty ? 'general' : category,
      _isEmergency,
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initialText != null;

    return AlertDialog(
      title: Text(isEdit ? 'Edit Phrase' : 'New Phrase'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          TextField(
            controller: _textController,
            autofocus: true,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Phrase',
              border: OutlineInputBorder(),
            ),
          ),
          TextField(
            controller: _categoryController,
            decoration: const InputDecoration(
              labelText: 'Category (optional)',
              hintText: 'e.g. Greetings, Needs',
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            title: const Text('Emergency phrase'),
            subtitle: const Text('Shows on the emergency screen'),
            value: _isEmergency,
            onChanged: (v) => setState(() => _isEmergency = v),
            contentPadding: EdgeInsets.zero,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(isEdit ? 'Save' : 'Add'),
        ),
      ],
    );
  }
}

// ── Empty state ──────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.base,
        children: [
          Icon(Icons.chat_bubble_outline_rounded,
              size: 64, color: theme.colorScheme.outlineVariant),
          Text(
            'No quick phrases yet',
            style: theme.textTheme.titleMedium
                ?.copyWith(color: theme.colorScheme.outline),
          ),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add your first phrase'),
          ),
        ],
      ),
    );
  }
}
