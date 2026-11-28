import 'package:flutter/material.dart';

import '../motion/press_effect.dart';
import 'app_colors.dart';

enum AppButtonVariant { filled, outlined, text }

/// Tombol sederhana dengan tiga varian. Tanpa gradasi, glow, atau bayangan.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = AppButtonVariant.filled,
    this.isLoading = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonVariant variant;
  final bool isLoading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    final enabled = onPressed != null && !isLoading;
    final animate = !MediaQuery.disableAnimationsOf(context);

    final Color background;
    final Color foreground;
    final Border? border;
    switch (variant) {
      case AppButtonVariant.filled:
        background = enabled ? palette.accent : palette.surfaceMuted;
        foreground = enabled ? palette.onAccent : palette.textMuted;
        border = null;
      case AppButtonVariant.outlined:
        background = palette.surface;
        foreground = enabled ? palette.text : palette.textMuted;
        border = Border.all(color: palette.border);
      case AppButtonVariant.text:
        background = Colors.transparent;
        foreground = enabled ? palette.accent : palette.textMuted;
        border = null;
    }

    final content = isLoading
        ? SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(foreground),
            ),
          )
        : Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: foreground),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          );

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: PressEffect(
        onTap: enabled ? onPressed : null,
        child: AnimatedContainer(
          duration: animate ? const Duration(milliseconds: 120) : Duration.zero,
          width: expand ? double.infinity : null,
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(12),
            border: border,
          ),
          child: Center(widthFactor: expand ? null : 1, child: content),
        ),
      ),
    );
  }
}
