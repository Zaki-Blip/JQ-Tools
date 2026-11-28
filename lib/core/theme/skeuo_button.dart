import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../motion/press_effect.dart';
import 'app_colors.dart';
import 'low_power_provider.dart';
import 'skeuo_decorations.dart';

/// Tombol timbul skeuomorphism dengan sentuhan pencahayaan realistis.
class SkeuoButton extends ConsumerStatefulWidget {
  const SkeuoButton({
    super.key,
    required this.onPressed,
    this.text,
    this.icon,
    this.child,
    this.baseColor = AppColors.primary,
    this.textColor = AppColors.textDark,
    this.borderRadius = 18,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    this.isFullWidth = false,
    this.isLoading = false,
  }) : assert(child != null || text != null, 'Berikan text atau child');

  final VoidCallback? onPressed;
  final String? text;
  final Widget? icon;
  final Widget? child;
  final Color baseColor;
  final Color textColor;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final bool isFullWidth;
  final bool isLoading;

  @override
  ConsumerState<SkeuoButton> createState() => _SkeuoButtonState();
}

class _SkeuoButtonState extends ConsumerState<SkeuoButton> {
  bool _isDown = false;

  @override
  Widget build(BuildContext context) {
    final lowPower = ref.watch(lowPowerModeProvider);
    final isEnabled = widget.onPressed != null && !widget.isLoading;

    final effectiveColor = isEnabled
        ? widget.baseColor
        : widget.baseColor.withValues(alpha: 0.5);

    Widget inner;
    if (widget.isLoading) {
      inner = const SizedBox(
        height: 20,
        width: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2.2,
          valueColor: AlwaysStoppedAnimation<Color>(AppColors.textDark),
        ),
      );
    } else if (widget.child != null) {
      inner = widget.child!;
    } else {
      inner = Row(
        mainAxisSize: widget.isFullWidth ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.icon != null) ...[widget.icon!, const SizedBox(width: 8)],
          Text(
            widget.text!,
            style: TextStyle(
              color: widget.textColor,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ],
      );
    }

    final boxDecoration = SkeuoDecorations.raised(
      base: effectiveColor,
      radius: widget.borderRadius,
      isPressed: _isDown,
      lowPower: lowPower,
    );

    return PressEffect(
      onTap: isEnabled ? widget.onPressed : null,
      child: Listener(
        onPointerDown: (_) {
          if (isEnabled) setState(() => _isDown = true);
        },
        onPointerUp: (_) {
          if (_isDown) setState(() => _isDown = false);
        },
        onPointerCancel: (_) {
          if (_isDown) setState(() => _isDown = false);
        },
        child: Container(
          width: widget.isFullWidth ? double.infinity : null,
          padding: widget.padding,
          decoration: boxDecoration,
          child: Center(
            widthFactor: widget.isFullWidth ? null : 1.0,
            child: inner,
          ),
        ),
      ),
    );
  }
}
