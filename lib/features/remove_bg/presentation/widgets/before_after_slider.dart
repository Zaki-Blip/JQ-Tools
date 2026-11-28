import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import 'checker_background.dart';

/// Perbandingan sebelum/sesudah dengan garis pemisah yang bisa digeser.
class BeforeAfterSlider extends StatelessWidget {
  const BeforeAfterSlider({
    super.key,
    required this.originalImageBytes,
    required this.cutoutImageBytes,
    required this.splitRatio,
    required this.onSplitChanged,
    this.backgroundColor,
  });

  final Uint8List originalImageBytes;
  final Uint8List cutoutImageBytes;
  final double splitRatio;
  final ValueChanged<double> onSplitChanged;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final safeWidth = width <= 0 ? 1.0 : width;
        final splitX = (width * splitRatio).clamp(0.0, width);

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: (details) {
            onSplitChanged(
              (details.localPosition.dx / safeWidth).clamp(0.0, 1.0),
            );
          },
          onTapDown: (details) {
            onSplitChanged(
              (details.localPosition.dx / safeWidth).clamp(0.0, 1.0),
            );
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: backgroundColor == null
                    ? CheckerBackground(
                        child: Image.memory(
                          cutoutImageBytes,
                          fit: BoxFit.contain,
                          cacheWidth: 1600,
                          gaplessPlayback: true,
                        ),
                      )
                    : Container(
                        color: backgroundColor,
                        child: Image.memory(
                          cutoutImageBytes,
                          fit: BoxFit.contain,
                          cacheWidth: 1600,
                          gaplessPlayback: true,
                        ),
                      ),
              ),
              Positioned.fill(
                child: ClipRect(
                  clipper: _HorizontalSplitClipper(splitX: splitX),
                  child: Image.memory(
                    originalImageBytes,
                    fit: BoxFit.contain,
                    cacheWidth: 1600,
                    gaplessPlayback: true,
                  ),
                ),
              ),
              Positioned(
                left: splitX - 1,
                top: 0,
                bottom: 0,
                child: Container(width: 2, color: palette.surface),
              ),
              Positioned(
                left: splitX - 18,
                top: height / 2 - 18,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: palette.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: palette.border),
                  ),
                  child: Icon(
                    Icons.drag_indicator_rounded,
                    size: 18,
                    color: palette.text,
                  ),
                ),
              ),
              Positioned(left: 12, top: 12, child: _badge('ASLI')),
              Positioned(right: 12, top: 12, child: _badge('HASIL')),
            ],
          ),
        );
      },
    );
  }

  Widget _badge(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class _HorizontalSplitClipper extends CustomClipper<Rect> {
  const _HorizontalSplitClipper({required this.splitX});

  final double splitX;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, splitX, size.height);

  @override
  bool shouldReclip(covariant _HorizontalSplitClipper oldClipper) =>
      oldClipper.splitX != splitX;
}
