import 'package:flutter/material.dart';

/// Latar belakang pola catur (checkerboard) untuk visualisasi transparansi PNG.
class CheckerBackground extends StatelessWidget {
  const CheckerBackground({
    super.key,
    this.child,
    this.squareSize = 12.0,
    this.color1 = const Color(0xFFFFFFFF),
    this.color2 = const Color(0xFFE2E2E8),
  });

  final Widget? child;
  final double squareSize;
  final Color color1;
  final Color color2;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _CheckerPainter(
        squareSize: squareSize,
        color1: color1,
        color2: color2,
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

    // Gambar background solid color1 terlebih dahulu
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
