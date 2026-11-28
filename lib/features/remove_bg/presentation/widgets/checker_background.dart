import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Latar kotak-kotak netral untuk menunjukkan area transparan.
class CheckerBackground extends StatelessWidget {
  const CheckerBackground({
    super.key,
    this.child,
    this.squareSize = 12.0,
    this.color1,
    this.color2,
  });

  final Widget? child;
  final double squareSize;
  final Color? color1;
  final Color? color2;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return CustomPaint(
      painter: _CheckerPainter(
        squareSize: squareSize,
        color1: color1 ?? palette.checkerLight,
        color2: color2 ?? palette.checkerDark,
      ),
      child: child,
    );
  }
}

class _CheckerPainter extends CustomPainter {
  const _CheckerPainter({
    required this.squareSize,
    required this.color1,
    required this.color2,
  });

  final double squareSize;
  final Color color1;
  final Color color2;

  @override
  void paint(Canvas canvas, Size size) {
    final paint1 = Paint()..color = color1;
    final paint2 = Paint()..color = color2;
    canvas.drawRect(Offset.zero & size, paint1);

    final cols = (size.width / squareSize).ceil();
    final rows = (size.height / squareSize).ceil();
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if ((r + c) % 2 == 1) {
          canvas.drawRect(
            Rect.fromLTWH(
              c * squareSize,
              r * squareSize,
              squareSize,
              squareSize,
            ),
            paint2,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CheckerPainter oldDelegate) =>
      oldDelegate.squareSize != squareSize ||
      oldDelegate.color1 != color1 ||
      oldDelegate.color2 != color2;
}
