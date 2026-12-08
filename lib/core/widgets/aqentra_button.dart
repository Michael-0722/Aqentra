import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

enum ButtonVariant { primary, secondary, ghost, danger }

class AqentraButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final ButtonVariant variant;
  final bool isTactile;
  final bool isFullWidth;
  final bool isLoading;
  final IconData? icon;
  final IconData? trailingIcon;

  const AqentraButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = ButtonVariant.primary,
    this.isTactile = true,
    this.isFullWidth = false,
    this.isLoading = false,
    this.icon,
    this.trailingIcon,
  });

  @override
  State<AqentraButton> createState() => _AqentraButtonState();
}

class _AqentraButtonState extends State<AqentraButton> {
  bool _isPressed = false;

  void _handleTapDown(TapDownDetails details) {
    if (widget.onPressed == null || widget.isLoading) return;
    setState(() => _isPressed = true);
  }

  void _handleTapUp(TapUpDetails details) {
    if (widget.onPressed == null || widget.isLoading) return;
    setState(() => _isPressed = false);
  }

  void _handleTapCancel() {
    if (widget.onPressed == null || widget.isLoading) return;
    setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final bool disabled = widget.onPressed == null || widget.isLoading;
    final bool isTactileActive = widget.isTactile && widget.variant != ButtonVariant.ghost && !disabled;
    const double bevelHeight = 4.0;
    final double currentOffset = (isTactileActive && _isPressed) ? bevelHeight : 0.0;
    final double currentBevel = (isTactileActive && !_isPressed) ? bevelHeight : 0.0;

    Color bgColor;
    Color bevelColor;
    Color textColor;
    Border? border;

    switch (widget.variant) {
      case ButtonVariant.primary:
        bgColor = disabled ? AppColors.blurple.withValues(alpha: 0.5) : AppColors.blurple;
        bevelColor = disabled ? AppColors.blurpleBevel.withValues(alpha: 0.5) : AppColors.blurpleBevel;
        textColor = Colors.white;
        border = null;
        break;
      case ButtonVariant.secondary:
        final isDark = Theme.of(context).brightness == Brightness.dark;
        bgColor = disabled
            ? (isDark ? AppColors.darkBorder.withValues(alpha: 0.5) : AppColors.slateExtraLight)
            : (isDark ? AppColors.darkCardBg : AppColors.cardBg);
        bevelColor = isDark ? AppColors.darkBorder : AppColors.slateLight;
        textColor = disabled
            ? (isDark ? AppColors.darkTextMuted : AppColors.slate)
            : (isDark ? AppColors.darkText : AppColors.obsidian);
        border = Border.all(color: isDark ? AppColors.darkBorder : AppColors.slateLight, width: 1.5);
        break;
      case ButtonVariant.ghost:
        final isDark = Theme.of(context).brightness == Brightness.dark;
        bgColor = Colors.transparent;
        bevelColor = Colors.transparent;
        textColor = disabled
            ? (isDark ? AppColors.darkTextMuted : AppColors.slate)
            : AppColors.blurple;
        border = null;
        break;
      case ButtonVariant.danger:
        bgColor = disabled ? AppColors.coral.withValues(alpha: 0.5) : AppColors.coral;
        bevelColor = disabled ? AppColors.coralBevel.withValues(alpha: 0.5) : AppColors.coralBevel;
        textColor = Colors.white;
        border = null;
        break;
    }

    Widget content = Row(
      mainAxisSize: widget.isFullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (widget.isLoading)
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              valueColor: AlwaysStoppedAnimation<Color>(textColor),
            ),
          )
        else ...[
          if (widget.icon != null) ...[
            Icon(widget.icon, size: 18, color: textColor),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              widget.label,
              style: AppTypography.buttonText.copyWith(
                color: textColor,
                fontSize: widget.variant == ButtonVariant.ghost ? 14 : 15,
                height: 1.15,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (widget.trailingIcon != null) ...[
            const SizedBox(width: 8),
            Icon(widget.trailingIcon, size: 18, color: textColor),
          ],
        ],
      ],
    );

    return MouseRegion(
      cursor: disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
      child: GestureDetector(
        onTapDown: _handleTapDown,
        onTapUp: _handleTapUp,
        onTapCancel: _handleTapCancel,
        onTap: disabled ? null : widget.onPressed,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.only(bottom: bevelHeight),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 60),
            transform: Matrix4.translationValues(0, currentOffset, 0),
            width: widget.isFullWidth ? double.infinity : null,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(14),
              border: border,
              boxShadow: isTactileActive && currentBevel > 0
                  ? [
                      BoxShadow(
                        color: bevelColor,
                        offset: Offset(0, currentBevel),
                        blurRadius: 0,
                      ),
                    ]
                  : null,
            ),
            child: content,
          ),
        ),
      ),
    );
  }
}
