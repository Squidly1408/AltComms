import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../communication/presentation/providers/communication_provider.dart';
import '../providers/prediction_provider.dart';

/// Horizontal strip of next-word prediction chips displayed below the
/// message bar. Tapping a chip appends that word as a text message item.
class PredictionBar extends ConsumerWidget {
  const PredictionBar({super.key});

  static const _height = 44.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final predictions = ref.watch(predictionsProvider);

    if (predictions.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: _height,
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
          onTap: () async {
            final engine = ref.read(predictionEngineProvider);
            engine.recordWord(predictions[i]);
            await ref.read(messageBarProvider.notifier).addText(predictions[i]);
          },
        ),
      ),
    );
  }
}

class _PredictionChip extends StatelessWidget {
  final String word;
  final VoidCallback onTap;

  const _PredictionChip({required this.word, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      button: true,
      label: 'Predict: $word',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: theme.colorScheme.tertiaryContainer,
            borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
            border: Border.all(
              color: theme.colorScheme.tertiary.withAlpha(0x66),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                size: 12,
                color: theme.colorScheme.tertiary,
              ),
              Text(
                word,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onTertiaryContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
