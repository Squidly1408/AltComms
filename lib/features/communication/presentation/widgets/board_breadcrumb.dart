import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../boards/domain/entities/board.dart';
import '../../../boards/presentation/providers/board_provider.dart';
import '../../../../core/utils/haptics.dart';

/// Horizontal breadcrumb trail showing the current board navigation stack.
/// Tapping any crumb navigates back to that board.
class BoardBreadcrumb extends ConsumerWidget {
  const BoardBreadcrumb({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stack = ref.watch(boardNavigationProvider);
    if (stack.length <= 1) return const SizedBox.shrink();

    final theme = Theme.of(context);

    return SizedBox(
      height: AppSpacing.breadcrumbBarHeight,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int i = 0; i < stack.length; i++) ...[
              _Crumb(
                board: stack[i],
                isLast: i == stack.length - 1,
                onTap: i < stack.length - 1
                    ? () async {
                        await AltHaptics.selectionClick();
                        ref.read(boardNavigationProvider.notifier).popTo(stack[i]);
                      }
                    : null,
              ),
              if (i < stack.length - 1)
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: theme.colorScheme.outline,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Crumb extends StatelessWidget {
  final Board board;
  final bool isLast;
  final VoidCallback? onTap;

  const _Crumb({required this.board, required this.isLast, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      button: !isLast,
      label: isLast ? board.name : 'Go back to ${board.name}',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: isLast
                ? theme.colorScheme.primaryContainer
                : Colors.transparent,
            borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
          ),
          child: Text(
            board.name,
            style: theme.textTheme.labelMedium?.copyWith(
              color: isLast
                  ? theme.colorScheme.onPrimaryContainer
                  : theme.colorScheme.outline,
              fontWeight: isLast ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
