import 'dart:math';
import 'dart:typed_data';

/// Fungsi murni untuk mengolah mask AI. Semua operasi memakai typed data.
abstract final class MaskProcessor {
  /// Mengubah output ONNX (list bersarang atau Float32List) menjadi flat.
  static Float32List flattenOutput(Object? value, int expectedLength) {
    if (value is Float32List && value.length >= expectedLength) {
      return value.length == expectedLength
          ? value
          : Float32List.fromList(value.sublist(0, expectedLength));
    }

    final result = Float32List(expectedLength);
    var count = 0;

    void collect(Object? item) {
      if (count >= expectedLength) return;
      if (item is num) {
        result[count++] = item.toDouble();
        return;
      }
      if (item is Iterable) {
        for (final child in item) {
          if (count >= expectedLength) return;
          collect(child);
        }
      }
    }

    collect(value);
    if (count < expectedLength) {
      throw FormatException(
        'Output AI hanya berisi $count nilai, seharusnya $expectedLength.',
      );
    }
    return result;
  }

  /// Normalisasi min-max dengan pengaman NaN, infinity, dan max == min.
  static Float32List normalizeMinMax(Float32List raw) {
    if (raw.isEmpty) return Float32List(0);

    var minValue = double.infinity;
    var maxValue = double.negativeInfinity;
    for (final value in raw) {
      if (!value.isFinite) continue;
      if (value < minValue) minValue = value;
      if (value > maxValue) maxValue = value;
    }

    final out = Float32List(raw.length);
    if (!minValue.isFinite || !maxValue.isFinite) return out;

    final diff = maxValue - minValue;
    if (diff <= 1e-6) return out;

    for (var i = 0; i < raw.length; i++) {
      final value = raw[i];
      out[i] = value.isFinite
          ? ((value - minValue) / diff).clamp(0.0, 1.0)
          : 0.0;
    }
    return out;
  }

  /// Sigmoid lembut untuk mempertegas kontras tanpa tepi bergerigi.
  static Float32List applySoftSigmoid(
    Float32List mask, {
    double center = 0.5,
    double slope = 8.0,
  }) {
    final out = Float32List(mask.length);
    for (var i = 0; i < mask.length; i++) {
      final value = mask[i];
      if (!value.isFinite) {
        out[i] = 0;
        continue;
      }
      out[i] = (1.0 / (1.0 + exp(-slope * (value - center)))).clamp(0.0, 1.0);
    }
    return out;
  }

  /// Upscale mask ke resolusi gambar asli dengan bilinear.
  static Uint8List resizeMaskBilinear(
    Float32List src,
    int srcWidth,
    int srcHeight,
    int dstWidth,
    int dstHeight,
  ) {
    if (dstWidth <= 0 || dstHeight <= 0) return Uint8List(0);
    if (srcWidth <= 0 || srcHeight <= 0) {
      // Ukuran nol bukan kondisi fatal; hasilnya memang kosong.
      return Uint8List(0);
    }
    if (src.length < srcWidth * srcHeight) {
      throw ArgumentError('Data mask lebih pendek dari ukurannya.');
    }

    final dst = Uint8List(dstWidth * dstHeight);
    final xRatio = (srcWidth - 1) / max(1, dstWidth - 1);
    final yRatio = (srcHeight - 1) / max(1, dstHeight - 1);

    for (var y = 0; y < dstHeight; y++) {
      final srcY = y * yRatio;
      final y0 = srcY.floor().clamp(0, srcHeight - 1);
      final y1 = min(y0 + 1, srcHeight - 1);
      final yDiff = srcY - y0;
      final rowOffset = y * dstWidth;
      final srcRow0 = y0 * srcWidth;
      final srcRow1 = y1 * srcWidth;

      for (var x = 0; x < dstWidth; x++) {
        final srcX = x * xRatio;
        final x0 = srcX.floor().clamp(0, srcWidth - 1);
        final x1 = min(x0 + 1, srcWidth - 1);
        final xDiff = srcX - x0;

        final a = src[srcRow0 + x0];
        final b = src[srcRow0 + x1];
        final c = src[srcRow1 + x0];
        final d = src[srcRow1 + x1];
        final value =
            a * (1 - xDiff) * (1 - yDiff) +
            b * xDiff * (1 - yDiff) +
            c * (1 - xDiff) * yDiff +
            d * xDiff * yDiff;

        dst[rowOffset + x] = (value * 255.0).clamp(0.0, 255.0).round();
      }
    }
    return dst;
  }

  /// Erosi alpha untuk membuang halo warna latar.
  static Uint8List erodeAlpha(
    Uint8List mask,
    int width,
    int height, {
    int radius = 1,
  }) {
    if (width <= 0 || height <= 0) return Uint8List(0);
    if (mask.length < width * height) {
      throw ArgumentError('Data mask lebih pendek dari ukurannya.');
    }
    if (radius <= 0) return Uint8List.fromList(mask);

    final out = Uint8List(width * height);
    for (var y = 0; y < height; y++) {
      final yMin = max(0, y - radius);
      final yMax = min(height - 1, y + radius);
      for (var x = 0; x < width; x++) {
        final xMin = max(0, x - radius);
        final xMax = min(width - 1, x + radius);
        var minAlpha = 255;
        for (var cy = yMin; cy <= yMax && minAlpha > 0; cy++) {
          final rowOffset = cy * width;
          for (var cx = xMin; cx <= xMax; cx++) {
            final alpha = mask[rowOffset + cx];
            if (alpha < minAlpha) minAlpha = alpha;
            if (minAlpha == 0) break;
          }
        }
        out[y * width + x] = minAlpha;
      }
    }
    return out;
  }

  /// Box blur 1 px dua arah untuk menghaluskan tepi.
  static Uint8List blurAlpha(
    Uint8List mask,
    int width,
    int height, {
    int radius = 1,
  }) {
    if (width <= 0 || height <= 0) return Uint8List(0);
    if (mask.length < width * height) {
      throw ArgumentError('Data mask lebih pendek dari ukurannya.');
    }
    if (radius <= 0) return Uint8List.fromList(mask);

    final temp = Uint8List(width * height);
    final out = Uint8List(width * height);
    final windowSize = radius * 2 + 1;

    for (var y = 0; y < height; y++) {
      final rowOffset = y * width;
      var sum = 0;
      for (var i = -radius; i <= radius; i++) {
        sum += mask[rowOffset + i.clamp(0, width - 1)];
      }
      temp[rowOffset] = (sum / windowSize).round();

      for (var x = 1; x < width; x++) {
        final removeIdx = (x - 1 - radius).clamp(0, width - 1);
        final addIdx = (x + radius).clamp(0, width - 1);
        sum += mask[rowOffset + addIdx] - mask[rowOffset + removeIdx];
        temp[rowOffset + x] = (sum / windowSize).round();
      }
    }

    for (var x = 0; x < width; x++) {
      var sum = 0;
      for (var i = -radius; i <= radius; i++) {
        sum += temp[i.clamp(0, height - 1) * width + x];
      }
      out[x] = (sum / windowSize).round();

      for (var y = 1; y < height; y++) {
        final removeIdx = (y - 1 - radius).clamp(0, height - 1);
        final addIdx = (y + radius).clamp(0, height - 1);
        sum += temp[addIdx * width + x] - temp[removeIdx * width + x];
        out[y * width + x] = (sum / windowSize).round();
      }
    }
    return out;
  }

  /// Buang pulau kecil memakai BFS iteratif (bukan rekursif).
  /// Antrean memakai Int32List agar aman untuk gambar besar.
  static Uint8List removeIslands(
    Uint8List mask,
    int width,
    int height, {
    int minIslandPixels = 100,
    int threshold = 30,
  }) {
    if (width <= 0 || height <= 0) return Uint8List(0);
    final total = width * height;
    if (mask.length < total) {
      throw ArgumentError('Data mask lebih pendek dari ukurannya.');
    }

    final visited = Uint8List(total);
    final out = Uint8List.fromList(mask);
    final queue = Int32List(total);
    final safeThreshold = threshold.clamp(0, 255);
    final minSize = max(1, minIslandPixels);

    for (var y = 0; y < height; y++) {
      final rowOffset = y * width;
      for (var x = 0; x < width; x++) {
        final start = rowOffset + x;
        if (visited[start] != 0 || mask[start] < safeThreshold) continue;

        var head = 0;
        var tail = 0;
        queue[tail++] = start;
        visited[start] = 1;

        while (head < tail) {
          final index = queue[head++];
          final cy = index ~/ width;
          final cx = index - cy * width;

          if (cx > 0) {
            final next = index - 1;
            if (visited[next] == 0 && mask[next] >= safeThreshold) {
              visited[next] = 1;
              queue[tail++] = next;
            }
          }
          if (cx + 1 < width) {
            final next = index + 1;
            if (visited[next] == 0 && mask[next] >= safeThreshold) {
              visited[next] = 1;
              queue[tail++] = next;
            }
          }
          if (cy > 0) {
            final next = index - width;
            if (visited[next] == 0 && mask[next] >= safeThreshold) {
              visited[next] = 1;
              queue[tail++] = next;
            }
          }
          if (cy + 1 < height) {
            final next = index + width;
            if (visited[next] == 0 && mask[next] >= safeThreshold) {
              visited[next] = 1;
              queue[tail++] = next;
            }
          }
        }

        if (tail < minSize) {
          for (var i = 0; i < tail; i++) {
            out[queue[i]] = 0;
          }
        }
      }
    }
    return out;
  }

  /// Terapkan mask sebagai alpha pada RGBA.
  static Uint8List composeRgbaWithMask(
    Uint8List rgbaBytes,
    Uint8List alphaMask,
    int width,
    int height,
  ) {
    final pixelCount = width * height;
    if (pixelCount <= 0) return Uint8List(0);
    if (rgbaBytes.length < pixelCount * 4) {
      throw ArgumentError('Data RGBA lebih pendek dari ukurannya.');
    }
    if (alphaMask.length < pixelCount) {
      throw ArgumentError('Data mask lebih pendek dari ukurannya.');
    }

    final out = Uint8List(pixelCount * 4);
    for (var i = 0; i < pixelCount; i++) {
      final offset = i * 4;
      final originalAlpha = rgbaBytes[offset + 3];
      final maskAlpha = alphaMask[i];
      out[offset] = rgbaBytes[offset];
      out[offset + 1] = rgbaBytes[offset + 1];
      out[offset + 2] = rgbaBytes[offset + 2];
      out[offset + 3] = (originalAlpha * maskAlpha) ~/ 255;
    }
    return out;
  }

  /// Tempelkan hasil ke warna latar solid. [backgroundArgb] 0xAARRGGBB.
  static Uint8List blendRgbaOnBackground(
    Uint8List rgbaBytes,
    Uint8List alphaMask,
    int width,
    int height, {
    required int backgroundArgb,
  }) {
    final pixelCount = width * height;
    if (pixelCount <= 0) return Uint8List(0);
    if (rgbaBytes.length < pixelCount * 4) {
      throw ArgumentError('Data RGBA lebih pendek dari ukurannya.');
    }
    if (alphaMask.length < pixelCount) {
      throw ArgumentError('Data mask lebih pendek dari ukurannya.');
    }

    final bgR = (backgroundArgb >> 16) & 0xFF;
    final bgG = (backgroundArgb >> 8) & 0xFF;
    final bgB = backgroundArgb & 0xFF;
    final out = Uint8List(pixelCount * 4);

    for (var i = 0; i < pixelCount; i++) {
      final offset = i * 4;
      final effectiveAlpha = (rgbaBytes[offset + 3] * alphaMask[i]) ~/ 255;
      final inverse = 255 - effectiveAlpha;
      out[offset] = (rgbaBytes[offset] * effectiveAlpha + bgR * inverse) ~/ 255;
      out[offset + 1] =
          (rgbaBytes[offset + 1] * effectiveAlpha + bgG * inverse) ~/ 255;
      out[offset + 2] =
          (rgbaBytes[offset + 2] * effectiveAlpha + bgB * inverse) ~/ 255;
      out[offset + 3] = 255;
    }
    return out;
  }
}
