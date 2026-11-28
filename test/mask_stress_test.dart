import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jq_tools/features/remove_bg/domain/mask_processor.dart';

/// Mask sintetis: lingkaran besar (komponen utama) + beberapa noda kecil.
Uint8List _syntheticMask(int width, int height) {
  final mask = Uint8List(width * height);
  final cx = width / 2;
  final cy = height / 2;
  final radius = (width < height ? width : height) * 0.35;
  final rSquared = radius * radius;
  for (var y = 0; y < height; y++) {
    final dy = y - cy;
    final dySquared = dy * dy;
    final row = y * width;
    for (var x = 0; x < width; x++) {
      final dx = x - cx;
      if (dx * dx + dySquared <= rSquared) {
        mask[row + x] = 255;
      }
    }
  }
  // Noda terpisah yang harus dibuang island removal.
  for (var i = 0; i < 20; i++) {
    final x = (i * 97) % width;
    final y = (i * 53) % height;
    if (mask[y * width + x] == 0) mask[y * width + x] = 255;
  }
  return mask;
}

void main() {
  group('Post-processing pada mask kecil (B7)', () {
    test('mask 1x1 dan 2x2 tidak error', () {
      for (final size in [1, 2]) {
        final mask = Uint8List(size * size)..fillRange(0, size * size, 255);
        expect(MaskProcessor.erodeAlpha(mask, size, size).length, size * size);
        expect(MaskProcessor.blurAlpha(mask, size, size).length, size * size);
        expect(
          MaskProcessor.removeIslands(mask, size, size).length,
          size * size,
        );
      }
    });

    test('lebar/tinggi 0 mengembalikan data kosong', () {
      final mask = Uint8List(0);
      expect(MaskProcessor.erodeAlpha(mask, 0, 0), isEmpty);
      expect(MaskProcessor.blurAlpha(mask, 0, 0), isEmpty);
      expect(MaskProcessor.removeIslands(mask, 0, 0), isEmpty);
      expect(
        MaskProcessor.resizeMaskBilinear(Float32List(0), 0, 0, 10, 10),
        isEmpty,
      );
    });

    test('radius lebih besar dari gambar tetap aman', () {
      final mask = Uint8List(4 * 4)..fillRange(0, 16, 255);
      expect(MaskProcessor.erodeAlpha(mask, 4, 4, radius: 99).length, 16);
      expect(MaskProcessor.blurAlpha(mask, 4, 4, radius: 99).length, 16);
    });

    test('removeIslands tidak stack overflow untuk satu komponen besar', () {
      // 512x512 penuh 255: BFS harus mengunjungi semuanya tanpa rekursi.
      final mask = Uint8List(512 * 512)..fillRange(0, 512 * 512, 255);
      final cleaned = MaskProcessor.removeIslands(mask, 512, 512);
      expect(cleaned.length, 512 * 512);
      expect(cleaned.first, 255);
      expect(cleaned.last, 255);
    });
  });

  group('Post-processing pada mask besar 3000x3000 (B7)', () {
    const width = 3000;
    const height = 3000;

    test('erode + blur + island removal selesai wajar', () {
      final mask = _syntheticMask(width, height);
      final stopwatch = Stopwatch()..start();

      final eroded = MaskProcessor.erodeAlpha(mask, width, height, radius: 1);
      final blurred = MaskProcessor.blurAlpha(eroded, width, height, radius: 1);
      final cleaned = MaskProcessor.removeIslands(blurred, width, height);

      stopwatch.stop();
      expect(eroded.length, width * height);
      expect(blurred.length, width * height);
      expect(cleaned.length, width * height);
      // Longgar agar tidak flaky di mesin lambat, tapi tetap menangkap
      // algoritma yang macet (mis. rekursif atau O(n^2)).
      expect(
        stopwatch.elapsed,
        lessThan(const Duration(seconds: 25)),
        reason: 'Terlalu lambat: ${stopwatch.elapsed}',
      );
    });

    test('bilinear upscale 320 -> 2048 selesai wajar', () {
      final source = Float32List(320 * 320);
      for (var i = 0; i < source.length; i++) {
        source[i] = (i % 320) / 320;
      }
      final stopwatch = Stopwatch()..start();
      final resized = MaskProcessor.resizeMaskBilinear(
        source,
        320,
        320,
        2048,
        2048,
      );
      stopwatch.stop();

      expect(resized.length, 2048 * 2048);
      expect(resized.first, inInclusiveRange(0, 255));
      expect(
        stopwatch.elapsed,
        lessThan(const Duration(seconds: 15)),
        reason: 'Terlalu lambat: ${stopwatch.elapsed}',
      );
    });
  });

  group('Parsing output ONNX (B5)', () {
    test('menerima list bersarang [1][1][2][2]', () {
      final nested = [
        [
          [
            [0.1, 0.9],
            [0.2, 0.8],
          ],
        ],
      ];
      final flat = MaskProcessor.flattenOutput(nested, 4);
      expect(flat.length, 4);
      expect(flat[0], closeTo(0.1, 1e-6));
      expect(flat[1], closeTo(0.9, 1e-6));
      expect(flat[2], closeTo(0.2, 1e-6));
      expect(flat[3], closeTo(0.8, 1e-6));
    });

    test('output kurang dari yang diharapkan melempar FormatException', () {
      expect(
        () => MaskProcessor.flattenOutput([0.1, 0.2], 4),
        throwsFormatException,
      );
    });

    test('NaN dan nilai konstan tidak menghasilkan NaN', () {
      final raw = Float32List.fromList([
        double.nan,
        double.infinity,
        -double.infinity,
      ]);
      final normalized = MaskProcessor.normalizeMinMax(raw);
      expect(normalized.every((v) => v.isFinite), isTrue);

      final constant = MaskProcessor.normalizeMinMax(
        Float32List.fromList([2, 2, 2]),
      );
      expect(constant, everyElement(0.0));
    });
  });
}
