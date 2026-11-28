import 'dart:typed_data';

/// Hasil dari eksekusi pipeline AI Remove Background.
class RemoveBgResult {
  const RemoveBgResult({
    required this.originalImageBytes,
    required this.processedPngBytes,
    required this.alphaMask,
    required this.originalRgba,
    required this.width,
    required this.height,
  });

  /// Byte gambar asli (PNG/JPEG)
  final Uint8List originalImageBytes;

  /// Byte PNG transparan hasil akhir
  final Uint8List processedPngBytes;

  /// Alpha mask murni (ukuran width * height, nilai 0..255)
  final Uint8List alphaMask;

  /// Piksel RGBA gambar asli tanpa modifikasi alpha
  final Uint8List originalRgba;

  final int width;
  final int height;
}
