import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'skeuo_decorations.dart';

/// Sakelar toggle skeuomorphism dengan tombol timbul di dalam rel cekung.
class SkeuoToggle extends StatelessWidget {
  const SkeuoToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor = AppColors.accentMint,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 180),
        width: 58,
        height: 32,
        padding: const EdgeInsets.all(3),
        decoration: SkeuoDecorations.sunken(
          base: value ? activeColor : const Color(0xFFE2D6C0),
          radius: 16,
        ),
        child: AnimatedAlign(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 26,
            height: 26,
            decoration: SkeuoDecorations.raised(base: Colors.white, radius: 13),
          ),
        ),
      ),
    );
  }
}
