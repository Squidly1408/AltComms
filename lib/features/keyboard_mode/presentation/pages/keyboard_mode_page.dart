import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/haptics.dart';
import '../../../tts/data/tts_service.dart';
import '../../../communication/presentation/providers/communication_provider.dart';
import '../../../prediction/data/prediction_engine.dart';
import '../../../prediction/presentation/providers/prediction_provider.dart';

/// Full-keyboard text-entry mode for AAC users who prefer typing.
///
/// Shows a standard QWERTY keyboard with prediction bar, a text compose
/// area, and one-tap speak. Works alongside the symbol board (hybrid mode
/// when navigated to from communication_page).
class KeyboardModePage extends ConsumerStatefulWidget {
  const KeyboardModePage({super.key});

  @override
  ConsumerState<KeyboardModePage> createState() => _KeyboardModePageState();
}

class _KeyboardModePageState extends ConsumerState<KeyboardModePage> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _speak() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    await AltHaptics.success();
    await TtsService.instance.speak(text);
    PredictionEngine.instance
        .recordPhrase(text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList());

    // Also add to the message bar for cross-mode continuity
    await ref.read(messageBarProvider.notifier).addText(text);
    _controller.clear();
  }

  Future<void> _addWordFromPrediction(String word) async {
    final current = _controller.text;
    final needsSpace = current.isNotEmpty && !current.endsWith(' ');
    _controller.text = '${needsSpace ? '$current ' : current}$word ';
    _controller.selection = TextSelection.fromPosition(
      TextPosition(offset: _controller.text.length),
    );
    PredictionEngine.instance.recordWord(word);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final predictions = ref.watch(predictionsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Type to Speak'),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.grid_view_rounded),
            label: const Text('Symbols'),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Compose area
          Container(
            color: theme.colorScheme.surface,
            padding: const EdgeInsets.all(AppSpacing.base),
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              maxLines: 3,
              minLines: 2,
              textCapitalization: TextCapitalization.sentences,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                hintText: 'Type what you want to say…',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                ),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear_rounded),
                  tooltip: 'Clear',
                  onPressed: () => _controller.clear(),
                ),
              ),
              onSubmitted: (_) => _speak(),
            ),
          ),

          // Prediction chips
          if (predictions.isNotEmpty)
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.base,
                  vertical: 6,
                ),
                itemCount: predictions.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (context, i) => _PredictionChip(
                  word: predictions[i],
                  onTap: () => _addWordFromPrediction(predictions[i]),
                ),
              ),
            ),

          const Divider(height: 1),

          // Speak button
          Padding(
            padding: const EdgeInsets.all(AppSpacing.base),
            child: Semantics(
              button: true,
              label: 'Speak typed message',
              child: SizedBox(
                width: double.infinity,
                height: 64,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  icon: const Icon(Icons.volume_up_rounded, size: 28),
                  label: const Text('SPEAK'),
                  onPressed: _speak,
                ),
              ),
            ),
          ),

          // Common keyboard shortcuts
          Expanded(
            child: _QuickWordGrid(onWordTap: _addWordFromPrediction),
          ),
        ],
      ),
    );
  }
}

// ── Prediction chip ──────────────────────────────────────────────────────────

class _PredictionChip extends StatelessWidget {
  final String word;
  final VoidCallback onTap;

  const _PredictionChip({required this.word, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: 'Suggest: $word',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: theme.colorScheme.tertiaryContainer,
            borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Text(
            word,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onTertiaryContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Quick word grid ──────────────────────────────────────────────────────────

class _QuickWordGrid extends StatelessWidget {
  final void Function(String) onWordTap;

  const _QuickWordGrid({required this.onWordTap});

  static const _rows = [
    ['I', 'want', 'need', 'like', 'have', 'feel'],
    ['please', 'thank you', 'yes', 'no', 'help', 'stop'],
    ['more', 'finished', 'wait', 'okay', 'sorry', 'later'],
    ['happy', 'sad', 'angry', 'tired', 'hungry', 'hurt'],
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      itemCount: _rows.length,
      itemBuilder: (context, rowIndex) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: _rows[rowIndex].map((word) {
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Semantics(
                  button: true,
                  label: word,
                  child: InkWell(
                    onTap: () => onWordTap(word),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: theme.colorScheme.outlineVariant),
                      ),
                      child: Text(
                        word,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
