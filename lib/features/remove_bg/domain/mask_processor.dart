import 'dart:math';
import 'dart:typed_data';

/// Kumpulan fungsi murni untuk memproses mask keluaran AI.
/// Dirancang cepat, hemat memori, dan bebas dependensi UI (bisa dites murni).
abstract final class MaskProcessor {
  /// 1. Normalisasi Min-Max pada output model mentah.
  /// Memastikan rentang nilai berada pada 0.0 s.d 1.0.
  static Float32List normalizeMinMax(Float32List raw) {
    if (raw.isEmpty) return raw;
    var minVal = raw[0];
    var maxVal = raw[0];

    for (var i = 1; i < raw.length; i++) {
      final v = raw[i];
      if (v < minVal) minVal = v;
      if (v > maxVal) maxVal = v;
    }

    final diff = maxVal - minVal;
    final out = Float32List(raw.length);
    if (diff <= 1e-6) {
      return out; // Semua seragam (0)
    }

    for (var i = 0; i < raw.length; i++) {
      out[i] = ((raw[i] - minVal) / diff).clamp(0.0, 1.0);
    }
    return out;
  }

  /// 2. Sigmoid / soft thresholding untuk mempertegas kontras mask
  /// tanpa membuat tepian menjadi bergerigi.
  static Float32List applySoftSigmoid(
    Float32List mask, {
    double center = 0.5,
    double slope = 8.0,
  }) {
    final out = Float32List(mask.length);
    for (var i = 0; i < mask.length; i++) {
      final x = mask[i];
      // Sigmoid: 1 / (1 + exp(-slope * (x - center)))
      final val = 1.0 / (1.0 + exp(-slope * (x - center)));
      out[i] = val.clamp(0.0, 1.0);
    }
    return out;
  }

  /// 3. Upscale mask dari ukuran model (320x320) ke resolusi gambar asli
  /// menggunakan interpolasi bilinear. Menghasilkan Uint8List (0..255).
  static Uint8List resizeMaskBilinear(
    Float32List src,
    int srcW,
    int srcH,
    int dstW,
    int dstH,
  ) {
    final dst = Uint8List(dstW * dstH);
    final xRatio = (srcW - 1) / max(1, dstW - 1);
    final yRatio = (srcH - 1) / max(1, dstH - 1);

    for (var y = 0; y < dstH; y++) {
      final srcY = y * yRatio;
      final y0 = srcY.floor();
      final y1 = min(y0 + 1, srcH - 1);
      final yDiff = srcY - y0;

      final rowOffset = y * dstW;
      final srcRow0 = y0 * srcW;
      final srcRow1 = y1 * srcW;

      for (var x = 0; x < dstW; x++) {
        final srcX = x * xRatio;
        final x0 = srcX.floor();
        final x1 = min(x0 + 1, srcW - 1);
        final xDiff = srcX - x0;

        final a = src[srcRow0 + x0];
        final b = src[srcRow0 + x1];
        final c = src[srcRow1 + x0];
        final d = src[srcRow1 + x1];

        // Bilinear interpolation
        final val =
            a * (1 - xDiff) * (1 - yDiff) +
            b * xDiff * (1 - yDiff) +
            c * (1 - xDiff) * yDiff +
            d * xDiff * yDiff;

        dst[rowOffset + x] = (val * 255.0).clamp(0.0, 255.0).round();
      }
    }
    return dst;
  }

  /// 4. Erosi (kikis) 1 px pada alpha mask.
  /// Menghilangkan halo warna latar asli di sekeliling tepi objek.
  static Uint8List erodeAlpha(
    Uint8List mask,
    int width,
    int height, {
    int radius = 1,
  }) {
    if (radius <= 0) return Uint8List.fromList(mask);
    final out = Uint8List(width * height);

    for (var y = 0; y < height; y++) {
      final yMin = max(0, y - radius);
      final yMax = min(height - 1, y + radius);

      for (var x = 0; x < width; x++) {
        final xMin = max(0, x - radius);
        final xMax = min(width - 1, x + radius);

        var minAlpha = 255;
        for (var cy = yMin; cy <= yMax; cy++) {
          final rowOffset = cy * width;
          for (var cx = xMin; cx <= xMax; cx++) {
            final alpha = mask[rowOffset + cx];
            if (alpha < minAlpha) {
              minAlpha = alpha;
              if (minAlpha == 0) break;
            }
          }
          if (minAlpha == 0) break;
        }
        out[y * width + x] = minAlpha;
      }
    }
    return out;
  }

  /// 5. Blur kecil 1-2 px pada alpha untuk menghaluskan tepi.
  /// Dilakukan secara 2-pass (horizontal lalu vertical) agar hemat waktu O(N).
  static Uint8List blurAlpha(
    Uint8List mask,
    int width,
    int height, {
    int radius = 1,
  }) {
    if (radius <= 0) return Uint8List.fromList(mask);
    final temp = Uint8List(width * height);
    final out = Uint8List(width * height);
    final windowSize = radius * 2 + 1;

    // Pass 1: Horizontal Box Blur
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

    // Pass 2: Vertical Box Blur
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

  /// 6. Buang pulau-pulau noda kecil yang terpisah dari objek utama.
  /// Menggunakan algoritma Connected Components Labeling (BFS) cepat.
  static Uint8List removeIslands(
    Uint8List mask,
    int width,
    int height, {
    int minIslandPixels = 100,
    int threshold = 30,
  }) {
    final visited = Uint8List(width * height);
    final out = Uint8List.fromList(mask);

    // BFS queue dengan buffer statis agar tidak alokasi berulang
    final queueX = Int32List(width * height);
    final queueY = Int32List(width * height);

    for (var y = 0; y < height; y++) {
      final rowOffset = y * width;
      for (var x = 0; x < width; x++) {
        final idx = rowOffset + x;
        if (visited[idx] != 0 || mask[idx] < threshold) continue;

        // Mulai komponen baru
        var head = 0;
        var tail = 0;
        queueX[tail] = x;
        queueY[tail] = y;
        tail++;
        visited[idx] = 1;

        final componentIndices = <int>[idx];

        while (head < tail) {
          final cx = queueX[head];
          final cy = queueY[head];
          head++;

          // Periksa 4 tetangga (kiri, kanan, atas, bawah)
          final neighbors = [
            (cx - 1, cy),
            (cx + 1, cy),
            (cx, cy - 1),
            (cx, cy + 1),
          ];

          for (final (nx, ny) in neighbors) {
            if (nx >= 0 && nx < width && ny >= 0 && ny < height) {
              final nIdx = ny * width + nx;
              if (visited[nIdx] == 0 && mask[nIdx] >= threshold) {
                visited[nIdx] = 1;
                queueX[tail] = nx;
                queueY[tail] = ny;
                tail++;
                componentIndices.add(nIdx);
              }
            }
          }
        }

        // Jika ukuran pulau di bawah batas minimal, bersihkan noda
        if (componentIndices.length < minIslandPixels) {
          for (final pIdx in componentIndices) {
            out[pIdx] = 0;
          }
        }
      }
    }

    return out;
  }

  /// 7. Terapkan mask alpha ke gambar RGBA asli.
  /// Input: `rgbaBytes` (panjang width * height * 4).
  /// Output: byte RGBA baru dengan alpha digabungkan.
  static Uint8List composeRgbaWithMask(
    Uint8List rgbaBytes,
    Uint8List alphaMask,
    int width,
    int height,
  ) {
    final length = width * height;
    final out = Uint8List(length * 4);

    for (var i = 0; i < length; i++) {
      final srcOffset = i * 4;
      final origAlpha = rgbaBytes[srcOffset + 3];
      final maskAlpha = alphaMask[i];

      // Padukan alpha asli dan alpha mask
      final finalAlpha = (origAlpha * maskAlpha) ~/ 255;

      out[srcOffset] = rgbaBytes[srcOffset]; // R
      out[srcOffset + 1] = rgbaBytes[srcOffset + 1]; // G
      out[srcOffset + 2] = rgbaBytes[srcOffset + 2]; // B
      out[srcOffset + 3] = finalAlpha; // A
    }

    return out;
  }
}
