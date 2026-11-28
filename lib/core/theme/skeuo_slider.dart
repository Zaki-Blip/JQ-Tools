import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'skeuo_decorations.dart';

/// Slider skeuomorphism dengan rel cekung dan handle timbul.
class SkeuoSlider extends StatelessWidget {
  const SkeuoSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0.0,
    this.max = 1.0,
    this.activeColor = AppColors.primary,
  });

  final double value;
  final ValueChanged<double> onChanged;
  final double min;
  final double max;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    final normalized = ((value - min) / (max - min)).clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final trackWidth = constraints.maxWidth;
        final thumbSize = 24.0;
        final activeWidth = (trackWidth - thumbSize) * normalized;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: (details) {
            final localX = (details.localPosition.dx - thumbSize / 2).clamp(
              0.0,
              trackWidth - thumbSize,
            );
            final ratio = localX / (trackWidth - thumbSize);
            onChanged(min + ratio * (max - min));
          },
          onTapDown: (details) {
            final localX = (details.localPosition.dx - thumbSize / 2).clamp(
              0.0,
              trackWidth - thumbSize,
            );
            final ratio = localX / (trackWidth - thumbSize);
            onChanged(min + ratio * (max - min));
          },
          child: SizedBox(
            height: 38,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                // Rel cekung
                Container(
                  height: 12,
                  decoration: SkeuoDecorations.sunken(
                    base: const Color(0xFFE8DECC),
                    radius: 6,
                  ),
                ),
                // Rel aktif
                Container(
                  height: 12,
                  width: activeWidth + thumbSize / 2,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    gradient: LinearGradient(
                      colors: [activeColor.withValues(alpha: 0.8), activeColor],
                    ),
                  ),
                ),
                // Thumb timbul
                Positioned(
                  left: activeWidth,
                  child: Container(
                    width: thumbSize,
                    height: thumbSize,
                    decoration: SkeuoDecorations.raised(
                      base: Colors.white,
                      radius: thumbSize / 2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
