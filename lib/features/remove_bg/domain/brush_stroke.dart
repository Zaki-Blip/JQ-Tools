import 'dart:math';
import 'dart:typed_data';

enum StrokeMode {
  erase, // Hapus (jadikan transparan / alpha = 0)
  restore, // Pulihkan (tampilkan objek / alpha = 255)
}

/// Representasi satu goresan kuas manual.
///
/// Menyimpan riwayat goresan secara vektor agar sangat hemat memori (bukan
/// bitmap). [radiusFraction] adalah radius kuas relatif terhadap lebar gambar
/// (0.01 = 1% lebar), sehingga hasilnya sama di layar mana pun dan saat ekspor.
class BrushStroke {
  BrushStroke({
    required this.mode,
    required this.radiusFraction,
    List<(double x, double y)>? points,
  }) : points = points ?? [];

  final StrokeMode mode;
  final double radiusFraction;
  final List<(double x, double y)> points;

  void addPoint(double x, double y) {
    points.add((x, y));
  }

  /// Terapkan satu goresan ke alpha mask.
  void applyToMask(Uint8List mask, int width, int height) {
    if (points.isEmpty || width <= 0 || height <= 0) return;

    final targetAlpha = mode == StrokeMode.erase ? 0 : 255;
    final r = max(1, (radiusFraction * width).round());
    final rSquared = r * r;

    for (var pIdx = 0; pIdx < points.length; pIdx++) {
      final (px, py) = points[pIdx];
      final cx = (px * width).round();
      final cy = (py * height).round();

      // Jika ada titik sebelumnya, interpolasikan garis agar goresan mulus.
      if (pIdx > 0) {
        final (prevX, prevY) = points[pIdx - 1];
        final prevCx = (prevX * width).round();
        final prevCy = (prevY * height).round();
        _drawSegment(
          mask,
          width,
          height,
          prevCx,
          prevCy,
          cx,
          cy,
          r,
          rSquared,
          targetAlpha,
        );
      } else {
        _drawCircle(mask, width, height, cx, cy, r, rSquared, targetAlpha);
      }
    }
  }

  static void _drawCircle(
    Uint8List mask,
    int width,
    int height,
    int cx,
    int cy,
    int r,
    int rSquared,
    int targetAlpha,
  ) {
    final minY = max(0, cy - r);
    final maxY = min(height - 1, cy + r);
    final minX = max(0, cx - r);
    final maxX = min(width - 1, cx + r);

    for (var y = minY; y <= maxY; y++) {
      final dy = y - cy;
      final dySq = dy * dy;
      final rowOffset = y * width;
      for (var x = minX; x <= maxX; x++) {
        final dx = x - cx;
        if (dx * dx + dySq <= rSquared) {
          mask[rowOffset + x] = targetAlpha;
        }
      }
    }
  }

  static void _drawSegment(
    Uint8List mask,
    int width,
    int height,
    int x0,
    int y0,
    int x1,
    int y1,
    int r,
    int rSquared,
    int targetAlpha,
  ) {
    final dx = (x1 - x0).abs();
    final dy = (y1 - y0).abs();
    final distance = sqrt(dx * dx + dy * dy);
    final steps = max(1, (distance / max(1, r / 2)).ceil());

    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final cx = (x0 + (x1 - x0) * t).round();
      final cy = (y0 + (y1 - y0) * t).round();
      _drawCircle(mask, width, height, cx, cy, r, rSquared, targetAlpha);
    }
  }
}

/// Helper untuk merender ulang mask dari base AI mask + daftar goresan.
Uint8List renderCompositeMask({
  required Uint8List baseMask,
  required List<BrushStroke> strokes,
  required int width,
  required int height,
}) {
  if (width <= 0 || height <= 0) return Uint8List(0);
  final mask = Uint8List.fromList(baseMask);
  for (final stroke in strokes) {
    stroke.applyToMask(mask, width, height);
  }
  return mask;
}
