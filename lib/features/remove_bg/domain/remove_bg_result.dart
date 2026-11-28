import 'dart:typed_data';

/// Hasil pipeline Remove Background yang aman dikirim antar-isolate.
class RemoveBgResult {
  const RemoveBgResult({
    required this.originalImageBytes,
    required this.processedPngBytes,
    required this.originalRgba,
    required this.alphaMask,
    required this.width,
    required this.height,
  });

  /// Byte gambar asli (JPG/PNG/WEBP) untuk ditampilkan sebagai "sebelum".
  final Uint8List originalImageBytes;

  /// PNG transparan hasil komposisi AI.
  final Uint8List processedPngBytes;

  /// RGBA gambar asli yang sudah diperkecil (dipakai untuk ekspor ulang).
  final Uint8List originalRgba;

  /// Mask alpha 0..255, panjang width * height.
  final Uint8List alphaMask;

  final int width;
  final int height;
}
