import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:jq_tools/features/remove_bg/domain/mask_processor.dart';

void main() {
  group('MaskProcessor Unit Tests', () {
    test('normalizeMinMax converts values to 0.0 - 1.0 range', () {
      final input = Float32List.fromList([-2.0, 0.0, 2.0]);
      final output = MaskProcessor.normalizeMinMax(input);

      expect(output.length, 3);
      expect(output[0], closeTo(0.0, 1e-4));
      expect(output[1], closeTo(0.5, 1e-4));
      expect(output[2], closeTo(1.0, 1e-4));
    });

    test('normalizeMinMax handles uniform values safely', () {
      final input = Float32List.fromList([5.0, 5.0, 5.0]);
      final output = MaskProcessor.normalizeMinMax(input);

      expect(output[0], 0.0);
      expect(output[1], 0.0);
    });

    test('applySoftSigmoid scales smoothly around center', () {
      final input = Float32List.fromList([0.1, 0.5, 0.9]);
      final output = MaskProcessor.applySoftSigmoid(input, center: 0.5);

      expect(output[1], closeTo(0.5, 1e-2));
      expect(output[0], lessThan(0.5));
      expect(output[2], greaterThan(0.5));
    });

    test('resizeMaskBilinear scales 2x2 to 4x4', () {
      final src = Float32List.fromList([
        0.0, 1.0, //
        1.0, 0.0,
      ]);
      final dst = MaskProcessor.resizeMaskBilinear(src, 2, 2, 4, 4);

      expect(dst.length, 16);
      expect(dst[0], 0); // (0,0)
      expect(dst[3], 255); // (3,0)
    });

    test('erodeAlpha shrinks foreground boundary', () {
      // 3x3 with only center pixel surrounded by 0
      final mask = Uint8List.fromList([
        0, 0, 0, //
        0, 255, 0, //
        0, 0, 0,
      ]);
      final eroded = MaskProcessor.erodeAlpha(mask, 3, 3, radius: 1);

      // Since radius 1 includes surrounding 0s, center must become 0
      expect(eroded[4], 0);
    });

    test('blurAlpha softens sharp edges', () {
      final mask = Uint8List.fromList([
        0, 255, 255, //
        0, 255, 255, //
        0, 255, 255,
      ]);
      final blurred = MaskProcessor.blurAlpha(mask, 3, 3, radius: 1);

      expect(blurred.length, 9);
      // Center pixel should be between 0 and 255
      expect(blurred[4], greaterThan(0));
      expect(blurred[4], lessThan(255));
    });

    test('removeIslands eliminates small disconnected noise', () {
      // 5x5 grid with one 1-pixel noise island and one 2x2 large island
      final mask = Uint8List(25);
      // Small noise at (0,0)
      mask[0] = 255;
      // Large island at (3,3), (3,4), (4,3), (4,4)
      mask[3 * 5 + 3] = 255;
      mask[3 * 5 + 4] = 255;
      mask[4 * 5 + 3] = 255;
      mask[4 * 5 + 4] = 255;

      final cleaned = MaskProcessor.removeIslands(
        mask,
        5,
        5,
        minIslandPixels: 3,
        threshold: 128,
      );

      // Small island was size 1 (< 3), so removed
      expect(cleaned[0], 0);
      // Large island was size 4 (>= 3), so preserved
      expect(cleaned[3 * 5 + 3], 255);
      expect(cleaned[4 * 5 + 4], 255);
    });

    test('composeRgbaWithMask multiplies alpha channels correctly', () {
      // 1 pixel RGBA: [255, 100, 50, 255]
      final rgba = Uint8List.fromList([255, 100, 50, 255]);
      final alpha = Uint8List.fromList([128]);

      final result = MaskProcessor.composeRgbaWithMask(rgba, alpha, 1, 1);
      expect(result[0], 255); // R
      expect(result[1], 100); // G
      expect(result[2], 50); // B
      expect(result[3], (255 * 128) ~/ 255); // A
    });
  });
}
