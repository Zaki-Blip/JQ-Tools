import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:jq_tools/features/remove_bg/domain/brush_stroke.dart';

void main() {
  group('BrushStroke Unit Tests', () {
    test('Erase stroke sets mask alpha to 0', () {
      final mask = Uint8List(10 * 10)..fillRange(0, 100, 255);
      final stroke = BrushStroke(
        mode: StrokeMode.erase,
        radius: 2,
        points: [(0.5, 0.5)], // center
      );

      stroke.applyToMask(mask, 10, 10);
      // Center at 5,5 must be 0
      expect(mask[5 * 10 + 5], 0);
      // Far corner (0,0) should remain 255
      expect(mask[0], 255);
    });

    test('Restore stroke sets mask alpha to 255', () {
      final mask = Uint8List(10 * 10)..fillRange(0, 100, 0);
      final stroke = BrushStroke(
        mode: StrokeMode.restore,
        radius: 2,
        points: [(0.5, 0.5)],
      );

      stroke.applyToMask(mask, 10, 10);
      expect(mask[5 * 10 + 5], 255);
      expect(mask[0], 0);
    });

    test('renderCompositeMask applies multiple strokes in order', () {
      final base = Uint8List(10 * 10)..fillRange(0, 100, 255);
      final stroke1 = BrushStroke(
        mode: StrokeMode.erase,
        radius: 2,
        points: [(0.5, 0.5)],
      );
      final stroke2 = BrushStroke(
        mode: StrokeMode.restore,
        radius: 2,
        points: [(0.5, 0.5)],
      );

      // Erase then Restore
      final result = renderCompositeMask(
        baseMask: base,
        strokes: [stroke1, stroke2],
        width: 10,
        height: 10,
      );

      expect(result[5 * 10 + 5], 255);
    });
  });
}
