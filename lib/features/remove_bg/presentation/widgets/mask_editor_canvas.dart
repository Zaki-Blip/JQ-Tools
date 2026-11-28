import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/brush_stroke.dart';
import 'checker_background.dart';

/// Kanvas kuas manual untuk merapikan mask.
///
/// Semua koordinat goresan dinormalisasi terhadap area gambar yang benar-benar
/// tampil (hasil `BoxFit.contain`), bukan terhadap seluruh kotak widget. Dengan
/// begitu goresan tetap pas meskipun gambar berletterbox.
class MaskEditorCanvas extends StatefulWidget {
  const MaskEditorCanvas({
    super.key,
    required this.originalImageBytes,
    required this.cutoutImageBytes,
    required this.imageWidth,
    required this.imageHeight,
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
  final int imageWidth;
  final int imageHeight;
  final List<BrushStroke> strokes;
  final BrushStroke? activeStroke;
  final StrokeMode strokeMode;
  final double brushRadius; // radius tampilan dalam logical pixel
  final void Function(double normX, double normY, double radiusFraction)
  onStrokeStart;
  final void Function(double normX, double normY) onStrokeUpdate;
  final VoidCallback onStrokeEnd;
  final Color? backgroundColor;

  @override
  State<MaskEditorCanvas> createState() => _MaskEditorCanvasState();
}

class _MaskEditorCanvasState extends State<MaskEditorCanvas> {
  Offset? _cursorPos;

  /// Area gambar di dalam kotak widget (hasil BoxFit.contain).
  Rect _imageRect(Size box) {
    final imageWidth = widget.imageWidth <= 0
        ? 1.0
        : widget.imageWidth.toDouble();
    final imageHeight = widget.imageHeight <= 0
        ? 1.0
        : widget.imageHeight.toDouble();
    final fitted = applyBoxFit(
      BoxFit.contain,
      Size(imageWidth, imageHeight),
      box,
    );
    final size = fitted.destination;
    return Rect.fromLTWH(
      (box.width - size.width) / 2,
      (box.height - size.height) / 2,
      size.width,
      size.height,
    );
  }

  Offset _toNorm(Offset local, Rect rect) {
    if (rect.width <= 0 || rect.height <= 0) return Offset.zero;
    return Offset(
      ((local.dx - rect.left) / rect.width).clamp(0.0, 1.0),
      ((local.dy - rect.top) / rect.height).clamp(0.0, 1.0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final box = Size(constraints.maxWidth, constraints.maxHeight);
        final rect = _imageRect(box);

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (details) {
            final norm = _toNorm(details.localPosition, rect);
            setState(() => _cursorPos = details.localPosition);
            widget.onStrokeStart(
              norm.dx,
              norm.dy,
              widget.brushRadius / rect.width,
            );
          },
          onPanUpdate: (details) {
            final norm = _toNorm(details.localPosition, rect);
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
              Positioned.fill(
                child: widget.backgroundColor == null
                    ? CheckerBackground(
                        child: Image.memory(
                          widget.cutoutImageBytes,
                          fit: BoxFit.contain,
                          cacheWidth: 1600,
                          gaplessPlayback: true,
                        ),
                      )
                    : Container(
                        color: widget.backgroundColor,
                        child: Image.memory(
                          widget.cutoutImageBytes,
                          fit: BoxFit.contain,
                          cacheWidth: 1600,
                          gaplessPlayback: true,
                        ),
                      ),
              ),
              Positioned.fill(
                child: CustomPaint(
                  painter: _StrokePainter(
                    strokes: widget.strokes,
                    activeStroke: widget.activeStroke,
                    imageRect: rect,
                  ),
                ),
              ),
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
                              ? palette.danger
                              : palette.success,
                          width: 2,
                        ),
                        color:
                            (widget.strokeMode == StrokeMode.erase
                                    ? palette.danger
                                    : palette.success)
                                .withValues(alpha: 0.2),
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
}

class _StrokePainter extends CustomPainter {
  const _StrokePainter({
    required this.strokes,
    required this.activeStroke,
    required this.imageRect,
  });

  final List<BrushStroke> strokes;
  final BrushStroke? activeStroke;
  final Rect imageRect;

  @override
  void paint(Canvas canvas, Size size) {
    void draw(BrushStroke stroke) {
      if (stroke.points.isEmpty) return;
      final radius = stroke.radiusFraction * imageRect.width;
      if (radius <= 0) return;
      final paint = Paint()
        ..color =
            (stroke.mode == StrokeMode.erase
                    ? const Color(0xFFFF5252)
                    : const Color(0xFF16A34A))
                .withValues(alpha: 0.4)
        ..strokeWidth = radius * 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      Offset toPixel((double, double) point) {
        final (px, py) = point;
        return Offset(
          imageRect.left + px * imageRect.width,
          imageRect.top + py * imageRect.height,
        );
      }

      if (stroke.points.length == 1) {
        canvas.drawCircle(
          toPixel(stroke.points.first),
          radius,
          paint..style = PaintingStyle.fill,
        );
      } else {
        final path = Path();
        final first = toPixel(stroke.points.first);
        path.moveTo(first.dx, first.dy);
        for (var i = 1; i < stroke.points.length; i++) {
          final p = toPixel(stroke.points[i]);
          path.lineTo(p.dx, p.dy);
        }
        canvas.drawPath(path, paint);
      }
    }

    for (final stroke in strokes) {
      draw(stroke);
    }
    if (activeStroke != null) {
      draw(activeStroke!);
    }
  }

  @override
  bool shouldRepaint(covariant _StrokePainter oldDelegate) => true;
}
