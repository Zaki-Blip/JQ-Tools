import 'package:flutter/material.dart';

import '../motion/press_effect.dart';
import 'app_colors.dart';

/// Chip pilihan sederhana: label, ikon opsional, dan titik warna opsional.
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.colorDot,
    this.colorDotBorder,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? colorDot;
  final Color? colorDotBorder;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    final foreground = selected ? palette.accent : palette.text;
    final animate = !MediaQuery.disableAnimationsOf(context);

    return PressEffect(
      onTap: onTap,
      child: AnimatedContainer(
        duration: animate ? const Duration(milliseconds: 120) : Duration.zero,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? palette.accent.withValues(alpha: 0.08)
              : palette.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? palette.accent : palette.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (colorDot != null) ...[
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: colorDot,
                  shape: BoxShape.circle,
                  border: Border.all(color: colorDotBorder ?? palette.border),
                ),
              ),
              const SizedBox(width: 8),
            ],
            if (icon != null) ...[
              Icon(icon, size: 16, color: foreground),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: foreground,
                fontSize: 13,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
