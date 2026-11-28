import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/skeuo_decorations.dart';
import 'checker_background.dart';

/// Komponen visual perbandingan Sebelum (Before) dan Sesudah (After)
/// dengan garis pemisah interaktif yang bisa digeser horizontal.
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
  final double splitRatio; // 0.0 s.d 1.0
  final ValueChanged<double> onSplitChanged;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final splitX = (w * splitRatio).clamp(0.0, w);

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: (details) {
            final newRatio = (details.localPosition.dx / w).clamp(0.0, 1.0);
            onSplitChanged(newRatio);
          },
          onTapDown: (details) {
            final newRatio = (details.localPosition.dx / w).clamp(0.0, 1.0);
            onSplitChanged(newRatio);
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 1. Lapisan Hasil AI (After) di sisi kanan / dasar
              Positioned.fill(
                child: backgroundColor == null
                    ? CheckerBackground(
                        child: Image.memory(
                          cutoutImageBytes,
                          fit: BoxFit.contain,
                        ),
                      )
                    : Container(
                        color: backgroundColor,
                        child: Image.memory(
                          cutoutImageBytes,
                          fit: BoxFit.contain,
                        ),
                      ),
              ),

              // 2. Lapisan Gambar Asli (Before) dipotong di batas splitX
              Positioned.fill(
                child: ClipRect(
                  clipper: _HorizontalSplitClipper(splitX: splitX),
                  child: Image.memory(originalImageBytes, fit: BoxFit.contain),
                ),
              ),

              // 3. Garis Pembatas
              Positioned(
                left: splitX - 1.5,
                top: 0,
                bottom: 0,
                child: Container(width: 3, color: Colors.white),
              ),

              // 4. Handle Geser Skeuomorphism di tengah garis
              Positioned(
                left: splitX - 18,
                top: h / 2 - 18,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: SkeuoDecorations.raised(
                    base: Colors.white,
                    radius: 18,
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.arrow_left_rounded,
                        size: 16,
                        color: AppColors.textDark,
                      ),
                      Icon(
                        Icons.arrow_right_rounded,
                        size: 16,
                        color: AppColors.textDark,
                      ),
                    ],
                  ),
                ),
              ),

              // 5. Label Petunjuk 'ASLI' dan 'HASIL'
              Positioned(left: 12, top: 12, child: _buildBadge('ASLI')),
              Positioned(right: 12, top: 12, child: _buildBadge('HASIL AI')),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBadge(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

class _HorizontalSplitClipper extends CustomClipper<Rect> {
  const _HorizontalSplitClipper({required this.splitX});
  final double splitX;

  @override
  Rect getClip(Size size) {
    return Rect.fromLTWH(0, 0, splitX, size.height);
  }

  @override
  bool shouldReclip(covariant _HorizontalSplitClipper oldClipper) =>
      oldClipper.splitX != splitX;
}
