import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/brush_stroke.dart';
import 'checker_background.dart';

/// Kanvas interaktif untuk merapikan mask secara manual menggunakan kuas.
class MaskEditorCanvas extends StatefulWidget {
  const MaskEditorCanvas({
    super.key,
    required this.originalImageBytes,
    required this.cutoutImageBytes,
    required this.strokes,
    required this.activeStroke,
    required this.strokeMode,
    required this.brushRadius,
    required this.onStrokeStart,
    required this.onStrokeUpdate,
    required this.onStrokeEnd,
    this.backgroundColor,
  });

  final Uint8List originalImageBytes;
  final Uint8List cutoutImageBytes;
  final List<BrushStroke> strokes;
  final BrushStroke? activeStroke;
  final StrokeMode strokeMode;
  final double brushRadius;
  final void Function(double normX, double normY) onStrokeStart;
  final void Function(double normX, double normY) onStrokeUpdate;
  final VoidCallback onStrokeEnd;
  final Color? backgroundColor;

  @override
  State<MaskEditorCanvas> createState() => _MaskEditorCanvasState();
}

class _MaskEditorCanvasState extends State<MaskEditorCanvas> {
  Offset? _cursorPos;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final boxW = constraints.maxWidth;
        final boxH = constraints.maxHeight;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (details) {
            final norm = _toNorm(details.localPosition, boxW, boxH);
            setState(() => _cursorPos = details.localPosition);
            widget.onStrokeStart(norm.dx, norm.dy);
          },
          onPanUpdate: (details) {
            final norm = _toNorm(details.localPosition, boxW, boxH);
            setState(() => _cursorPos = details.localPosition);
            widget.onStrokeUpdate(norm.dx, norm.dy);
          },
          onPanEnd: (_) {
            setState(() => _cursorPos = null);
            widget.onStrokeEnd();
          },
          onPanCancel: () {
            setState(() => _cursorPos = null);
            widget.onStrokeEnd();
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 1. Gambar Dasar
              Positioned.fill(
                child: widget.backgroundColor == null
                    ? CheckerBackground(
                        child: Image.memory(
                          widget.cutoutImageBytes,
                          fit: BoxFit.contain,
                        ),
                      )
                    : Container(
                        color: widget.backgroundColor,
                        child: Image.memory(
                          widget.cutoutImageBytes,
                          fit: BoxFit.contain,
                        ),
                      ),
              ),

              // 2. Overlay Goresan Kuas
              Positioned.fill(
                child: CustomPaint(
                  painter: _StrokePainter(
                    strokes: widget.strokes,
                    activeStroke: widget.activeStroke,
                  ),
                ),
              ),

              // 3. Lingkaran kursor kuas yang mengikuti sentuhan jari
              if (_cursorPos != null)
                Positioned(
                  left: _cursorPos!.dx - widget.brushRadius,
                  top: _cursorPos!.dy - widget.brushRadius,
                  child: IgnorePointer(
                    child: Container(
                      width: widget.brushRadius * 2,
                      height: widget.brushRadius * 2,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: widget.strokeMode == StrokeMode.erase
                              ? AppColors.danger
                              : AppColors.accentMint,
                          width: 2.0,
                        ),
                        color:
                            (widget.strokeMode == StrokeMode.erase
                                    ? AppColors.danger
                                    : AppColors.accentMint)
                                .withValues(alpha: 0.25),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Offset _toNorm(Offset local, double w, double h) {
    if (w <= 0 || h <= 0) return Offset.zero;
    return Offset(
      (local.dx / w).clamp(0.0, 1.0),
      (local.dy / h).clamp(0.0, 1.0),
    );
  }
}

class _StrokePainter extends CustomPainter {
  const _StrokePainter({required this.strokes, required this.activeStroke});

  final List<BrushStroke> strokes;
  final BrushStroke? activeStroke;

  @override
  void paint(Canvas canvas, Size size) {
    void draw(BrushStroke stroke) {
      if (stroke.points.isEmpty) return;
      final paint = Paint()
        ..color =
            (stroke.mode == StrokeMode.erase
                    ? const Color(0xFFFF5252)
                    : const Color(0xFF69F0AE))
                .withValues(alpha: 0.45)
        ..strokeWidth = stroke.radius * 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      if (stroke.points.length == 1) {
        final (px, py) = stroke.points.first;
        final c = Offset(px * size.width, py * size.height);
        canvas.drawCircle(c, stroke.radius, paint..style = PaintingStyle.fill);
      } else {
        final path = Path();
        final (p0x, p0y) = stroke.points.first;
        path.moveTo(p0x * size.width, p0y * size.height);
        for (var i = 1; i < stroke.points.length; i++) {
          final (px, py) = stroke.points[i];
          path.lineTo(px * size.width, py * size.height);
        }
        canvas.drawPath(path, paint);
      }
    }

    for (final s in strokes) {
      draw(s);
    }
    if (activeStroke != null) {
      draw(activeStroke!);
    }
  }

  @override
  bool shouldRepaint(covariant _StrokePainter oldDelegate) => true;
}
