import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jq_tools/features/remove_bg/domain/brush_stroke.dart';

void main() {
  group('BrushStroke Unit Tests', () {
    test('Erase stroke sets mask alpha to 0', () {
      final mask = Uint8List(10 * 10)..fillRange(0, 100, 255);
      final stroke = BrushStroke(
        mode: StrokeMode.erase,
        radiusFraction: 0.2, // 20% x 10 px = radius 2 px
        points: [(0.5, 0.5)], // center
      );

      stroke.applyToMask(mask, 10, 10);
      // Center at 5,5 must be 0.
      expect(mask[5 * 10 + 5], 0);
      // Far corner (0,0) should remain 255.
      expect(mask[0], 255);
    });

    test('Restore stroke sets mask alpha to 255', () {
      final mask = Uint8List(10 * 10)..fillRange(0, 100, 0);
      final stroke = BrushStroke(
        mode: StrokeMode.restore,
        radiusFraction: 0.2,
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
        radiusFraction: 0.2,
        points: [(0.5, 0.5)],
      );
      final stroke2 = BrushStroke(
        mode: StrokeMode.restore,
        radiusFraction: 0.2,
        points: [(0.5, 0.5)],
      );

      final result = renderCompositeMask(
        baseMask: base,
        strokes: [stroke1, stroke2],
        width: 10,
        height: 10,
      );

      expect(result[5 * 10 + 5], 255);
    });

    test('radius is relative to image width, so it scales with resolution', () {
      final small = Uint8List(100 * 100)..fillRange(0, 10000, 255);
      final large = Uint8List(1000 * 1000)..fillRange(0, 1000000, 255);
      final smallStroke = BrushStroke(
        mode: StrokeMode.erase,
        radiusFraction: 0.05,
        points: [(0.5, 0.5)],
      );

      smallStroke.applyToMask(small, 100, 100);
      smallStroke.applyToMask(large, 1000, 1000);

      // Radius 5 px in the 100 px mask and 50 px in the 1000 px mask.
      expect(small[50 * 100 + 54], 0);
      expect(small[50 * 100 + 56], 255);
      expect(large[500 * 1000 + 545], 0);
      expect(large[500 * 1000 + 560], 255);
    });

    test('empty stroke and zero-size mask do not throw', () {
      final stroke = BrushStroke(mode: StrokeMode.erase, radiusFraction: 0.1);
      final mask = Uint8List(0);
      expect(() => stroke.applyToMask(mask, 0, 0), returnsNormally);
      expect(
        renderCompositeMask(
          baseMask: mask,
          strokes: [stroke],
          width: 0,
          height: 0,
        ),
        isEmpty,
      );
    });
  });
}
