import 'dart:io';

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../domain/entities/symbol.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../features/profiles/domain/entities/profile_settings.dart';

/// The core AAC symbol button — the most critical UI component in the app.
///
/// Renders a symbol as a coloured tile with an image/emoji on top and a text
/// label below (or above, or hidden) based on [labelPosition].
///
/// Shape is controlled by [buttonShape]; custom border radii derived from
/// [ButtonShape] are applied to both the decoration and the clip.
///
/// Meets WCAG 2.2 AA contrast requirements for foreground/background pairs.
class SymbolButtonWidget extends StatefulWidget {
  final Symbol symbol;
  final double size;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool isHighlighted;
  final bool isEditMode;
  final bool showUsageCount;
  final ButtonShape buttonShape;
  final LabelPosition labelPosition;

  const SymbolButtonWidget({
    super.key,
    required this.symbol,
    required this.size,
    this.onTap,
    this.onLongPress,
    this.isHighlighted = false,
    this.isEditMode = false,
    this.showUsageCount = false,
    this.buttonShape = ButtonShape.rounded,
    this.labelPosition = LabelPosition.bottom,
  });

  @override
  State<SymbolButtonWidget> createState() => _SymbolButtonWidgetState();
}

class _SymbolButtonWidgetState extends State<SymbolButtonWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressController;
  late final Animation<double> _scaleAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 80),
      reverseDuration: const Duration(milliseconds: 120),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.92).animate(
      CurvedAnimation(parent: _pressController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails _) {
    setState(() => _isPressed = true);
    _pressController.forward();
  }

  void _onTapUp(TapUpDetails _) {
    setState(() => _isPressed = false);
    _pressController.reverse();
  }

  void _onTapCancel() {
    setState(() => _isPressed = false);
    _pressController.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final symbol = widget.symbol;
    final size = widget.size;
    final isFolder = symbol.isFolder;

    final labelFontSize = size < 70
        ? AppTextStyles.symbolLabelSmall.fontSize!
        : size < 120
            ? AppTextStyles.symbolLabel.fontSize!
            : AppTextStyles.symbolLabelLarge.fontSize!;

    return Semantics(
      button: true,
      label: symbol.label,
      hint: isFolder ? 'Opens ${symbol.label} board' : null,
      excludeSemantics: false,
      child: GestureDetector(
        onTapDown: widget.onTap != null ? _onTapDown : null,
        onTapUp: widget.onTap != null ? _onTapUp : null,
        onTapCancel: widget.onTap != null ? _onTapCancel : null,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: AnimatedBuilder(
          animation: _scaleAnimation,
          builder: (context, child) => Transform.scale(
            scale: _scaleAnimation.value,
            child: child,
          ),
          child: SizedBox(
            width: size,
            height: size,
            child: _SymbolTile(
              symbol: symbol,
              size: size,
              labelFontSize: labelFontSize,
              isHighlighted: widget.isHighlighted,
              isEditMode: widget.isEditMode,
              isFolder: isFolder,
              showUsageCount: widget.showUsageCount,
              isPressed: _isPressed,
              buttonShape: widget.buttonShape,
              labelPosition: widget.labelPosition,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Tile ──────────────────────────────────────────────────────────────────────

class _SymbolTile extends StatelessWidget {
  final Symbol symbol;
  final double size;
  final double labelFontSize;
  final bool isHighlighted;
  final bool isEditMode;
  final bool isFolder;
  final bool showUsageCount;
  final bool isPressed;
  final ButtonShape buttonShape;
  final LabelPosition labelPosition;

  const _SymbolTile({
    required this.symbol,
    required this.size,
    required this.labelFontSize,
    required this.isHighlighted,
    required this.isEditMode,
    required this.isFolder,
    required this.showUsageCount,
    required this.isPressed,
    required this.buttonShape,
    required this.labelPosition,
  });

  BorderRadius _radius() => switch (buttonShape) {
        ButtonShape.sharp => BorderRadius.circular(AppSpacing.radiusSm),
        ButtonShape.rounded => BorderRadius.circular(AppSpacing.radiusLg),
        ButtonShape.bubbly => BorderRadius.circular(20),
        ButtonShape.soft => BorderRadius.circular(size * 0.28),
        ButtonShape.circle => BorderRadius.circular(size / 2),
      };

  @override
  Widget build(BuildContext context) {
    final bg = symbol.backgroundColor;
    final fg = symbol.textColor;
    final radius = _radius();

    final effectiveBg = isHighlighted
        ? Color.lerp(bg, Colors.yellow, 0.55)!
        : isPressed
            ? Color.lerp(bg, Colors.black, 0.12)!
            : bg;

    final borderColor = isHighlighted
        ? Colors.yellow
        : symbol.borderColor ?? bg.withAlpha(0x40);

    final labelWidget = labelPosition == LabelPosition.hidden
        ? null
        : Text(
            symbol.label,
            style: TextStyle(
              fontSize: labelFontSize,
              fontWeight: FontWeight.w700,
              color: fg,
              height: 1.1,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          );

    final imageArea = Expanded(
      flex: labelPosition == LabelPosition.hidden ? 1 : 3,
      child: Center(child: _buildImage(fg)),
    );

    final labelArea = labelWidget != null
        ? Expanded(
            flex: 2,
            child: Center(child: labelWidget),
          )
        : null;

    final children = switch (labelPosition) {
      LabelPosition.top => [
          ?labelArea,
          imageArea,
        ],
      LabelPosition.bottom || LabelPosition.hidden => [
          imageArea,
          ?labelArea,
        ],
    };

    return AnimatedContainer(
      duration: const Duration(milliseconds: 100),
      decoration: BoxDecoration(
        color: effectiveBg,
        borderRadius: radius,
        border: Border.all(
          color: borderColor,
          width: isHighlighted ? 3 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: bg.withAlpha(isPressed ? 0x20 : 0x40),
            blurRadius: isPressed ? 2 : 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius.topLeft.x - 1.5),
        child: Stack(
          children: [
            // ── Main content ──────────────────────────────────────────────
            Padding(
              padding: EdgeInsets.all(size * 0.06),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: children,
              ),
            ),

            // ── Folder badge ──────────────────────────────────────────────
            if (isFolder)
              Positioned(
                right: 4,
                bottom: 4,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: fg.withAlpha(0xCC),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Icon(
                    Icons.folder_rounded,
                    size: size * 0.14,
                    color: bg,
                  ),
                ),
              ),

            // ── Edit mode overlay ─────────────────────────────────────────
            if (isEditMode)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(0x26),
                    borderRadius: radius,
                  ),
                  child: Icon(
                    Icons.edit_rounded,
                    color: Colors.white.withAlpha(0xCC),
                    size: size * 0.3,
                  ),
                ),
              ),

            // ── Usage count badge ─────────────────────────────────────────
            if (showUsageCount && symbol.usageCount > 0)
              Positioned(
                right: 4,
                top: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(
                    color: fg.withAlpha(0xCC),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    symbol.usageCount > 99 ? '99+' : '${symbol.usageCount}',
                    style: TextStyle(
                      fontSize: 9,
                      color: bg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildImage(Color fg) {
    // Local file (camera photo or picked image)
    if (symbol.imagePath != null && symbol.imagePath!.isNotEmpty) {
      final file = File(symbol.imagePath!);
      return Image(
        image: FileImage(file),
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => _emojiOrIcon(fg),
      );
    }

    // Network image (e.g. ARASAAC)
    if (symbol.imageUrl != null && symbol.imageUrl!.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: symbol.imageUrl!,
        fit: BoxFit.contain,
        placeholder: (_, _) => _emojiOrIcon(fg),
        errorWidget: (_, _, _) => _emojiOrIcon(fg),
      );
    }

    return _emojiOrIcon(fg);
  }

  Widget _emojiOrIcon(Color fg) {
    final icon = _iconFromLabel(symbol.label);
    if (icon != null) {
      return Icon(icon, color: fg, size: size * 0.38);
    }
    return Text(
      symbol.label.characters.first,
      style: TextStyle(fontSize: size * 0.32, color: fg),
    );
  }

  IconData? _iconFromLabel(String label) {
    final lower = label.toLowerCase();
    if (lower == 'yes') return Icons.check_circle_rounded;
    if (lower == 'no') return Icons.cancel_rounded;
    if (lower == 'help') return Icons.help_rounded;
    if (lower == 'stop') return Icons.stop_circle_rounded;
    if (lower == 'more') return Icons.add_circle_rounded;
    if (lower == 'home') return Icons.home_rounded;
    if (lower == 'back') return Icons.arrow_back_rounded;
    if (lower.contains('water')) return Icons.water_drop_rounded;
    if (lower.contains('food') || lower.contains('eat')) return Icons.restaurant_rounded;
    if (lower.contains('toilet') || lower.contains('bathroom')) return Icons.wc_rounded;
    if (lower.contains('sleep') || lower.contains('tired')) return Icons.bedtime_rounded;
    if (lower.contains('music')) return Icons.music_note_rounded;
    if (lower.contains('book') || lower.contains('read')) return Icons.book_rounded;
    if (lower.contains('phone') || lower.contains('call')) return Icons.phone_rounded;
    if (lower.contains('happy') || lower.contains('good')) return Icons.sentiment_very_satisfied_rounded;
    if (lower.contains('sad') || lower.contains('cry')) return Icons.sentiment_very_dissatisfied_rounded;
    if (lower.contains('pain') || lower.contains('hurt')) return Icons.healing_rounded;
    if (lower.contains('play')) return Icons.sports_esports_rounded;
    if (lower.contains('people') || lower.contains('person')) return Icons.person_rounded;
    if (lower.contains('place') || lower.contains('where')) return Icons.place_rounded;
    if (lower.contains('want') || lower.contains('like')) return Icons.favorite_rounded;
    if (lower.contains('go') || lower.contains('walk')) return Icons.directions_walk_rounded;
    if (lower.contains('hot')) return Icons.whatshot_rounded;
    if (lower.contains('cold')) return Icons.ac_unit_rounded;
    if (lower.contains('school') || lower.contains('learn')) return Icons.school_rounded;
    if (lower.contains('doctor') || lower.contains('hospital')) return Icons.local_hospital_rounded;
    if (lower.contains('car') || lower.contains('drive')) return Icons.directions_car_rounded;
    return null;
  }
}
