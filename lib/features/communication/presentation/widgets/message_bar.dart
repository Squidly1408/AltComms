import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/haptics.dart';
import '../../../communication/domain/entities/message_item.dart';
import '../providers/communication_provider.dart';

/// The message construction bar at the top of the communication screen.
/// Shows selected symbols as chips; provides Speak, Backspace, and Clear controls.
class MessageBar extends ConsumerStatefulWidget {
  const MessageBar({super.key});

  @override
  ConsumerState<MessageBar> createState() => _MessageBarState();
}

class _MessageBarState extends ConsumerState<MessageBar> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(messageBarProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Scroll to end whenever items change
    if (items.isNotEmpty) _scrollToEnd();

    return Semantics(
      label: items.isEmpty
          ? 'Message bar, empty. Tap symbols to build a message.'
          : 'Message bar: ${items.map((i) => i.label).join(', ')}',
      child: Container(
        height: AppSpacing.messageBarHeight,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0D1B4B) : AppColors.messageBarBackground,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(0x33),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // ── Chips scroll area ────────────────────────────────────────
            Expanded(
              child: items.isEmpty
                  ? _EmptyMessageHint()
                  : _ChipList(
                      items: items,
                      scrollController: _scrollController,
                    ),
            ),

            // ── Controls ─────────────────────────────────────────────────
            _MessageBarControls(hasItems: items.isNotEmpty),
          ],
        ),
      ),
    );
  }
}

class _EmptyMessageHint extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Text(
        'Tap symbols to build a message…',
        style: TextStyle(
          color: Colors.white.withAlpha(0x80),
          fontSize: 15,
          fontStyle: FontStyle.italic,
        ),
      ),
    );
  }
}

class _ChipList extends ConsumerWidget {
  final List<MessageItem> items;
  final ScrollController scrollController;

  const _ChipList({required this.items, required this.scrollController});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView.separated(
      controller: scrollController,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(width: 6),
      itemBuilder: (context, index) => _MessageChip(
        item: items[index],
        onRemove: () => ref.read(messageBarProvider.notifier).removeAt(index),
      ),
    );
  }
}

class _MessageChip extends StatelessWidget {
  final MessageItem item;
  final VoidCallback onRemove;

  const _MessageChip({required this.item, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: item.label,
      hint: 'Tap to remove from message',
      button: true,
      child: GestureDetector(
        onTap: onRemove,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              constraints: const BoxConstraints(
                minWidth: AppSpacing.messageBarChipHeight,
                maxWidth: 160,
              ),
              height: AppSpacing.messageBarChipHeight,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.messageBarChip,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.white.withAlpha(0x33),
                  width: 1,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    item.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Positioned(
              top: 2,
              right: 2,
              child: Icon(
                Icons.close_rounded,
                size: 12,
                color: Colors.white.withAlpha(0x99),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageBarControls extends ConsumerWidget {
  final bool hasItems;

  const _MessageBarControls({required this.hasItems});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(messageBarProvider.notifier);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          // Backspace
          _ControlButton(
            icon: Icons.backspace_rounded,
            semanticLabel: 'Remove last word',
            color: Colors.white.withAlpha(0xCC),
            onTap: hasItems ? notifier.removeLast : null,
            onLongPress: hasItems ? notifier.clear : null,
          ),

          // Speak
          _SpeakButton(
            enabled: hasItems,
            onTap: hasItems ? () async {
              await notifier.speakAll();
            } : null,
          ),
        ],
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final String semanticLabel;
  final Color color;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const _ControlButton({
    required this.icon,
    required this.semanticLabel,
    required this.color,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      hint: onLongPress != null ? 'Long press to clear all' : null,
      child: GestureDetector(
        onTap: onTap != null
            ? () async {
                await AltHaptics.light();
                onTap!();
              }
            : null,
        onLongPress: onLongPress != null
            ? () async {
                await AltHaptics.heavy();
                onLongPress!();
              }
            : null,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(onTap != null ? 0x1A : 0x0D),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: onTap != null ? color : color.withAlpha(0x4D), size: 22),
        ),
      ),
    );
  }
}

class _SpeakButton extends StatelessWidget {
  final bool enabled;
  final VoidCallback? onTap;

  const _SpeakButton({required this.enabled, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Speak message',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 76,
          height: 48,
          decoration: BoxDecoration(
            color: enabled ? AppColors.speakButton : Colors.white.withAlpha(0x26),
            borderRadius: BorderRadius.circular(12),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: AppColors.speakButton.withAlpha(0x66),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 4,
            children: [
              Icon(
                Icons.volume_up_rounded,
                color: enabled ? Colors.white : Colors.white.withAlpha(0x4D),
                size: 18,
              ),
              Text(
                'Speak',
                style: TextStyle(
                  color: enabled ? Colors.white : Colors.white.withAlpha(0x4D),
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
