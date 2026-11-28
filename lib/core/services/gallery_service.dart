import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Layanan untuk menyimpan ke galeri foto dan berbagi (share) secara offline.
abstract final class GalleryService {
  /// Menyimpan byte gambar PNG ke galeri perangkat
  static Future<bool> saveImageToGallery(
    Uint8List pngBytes, {
    String? filename,
  }) async {
    try {
      final name =
          filename ??
          'JQ_RemoveBg_${DateTime.now().millisecondsSinceEpoch}.png';

      // Pastikan izin penyimpanan tersedia
      final hasAccess = await Gal.hasAccess();
      if (!hasAccess) {
        final granted = await Gal.requestAccess();
        if (!granted) return false;
      }

      await Gal.putImageBytes(pngBytes, name: name);
      return true;
    } catch (e) {
      debugPrint('Gal save error: $e');
      return false;
    }
  }

  /// Membagikan gambar via dialog share sistem (WhatsApp, Telegram, dll)
  static Future<void> shareImage(
    Uint8List pngBytes, {
    String text = 'Dibuat dengan JQ\' Tools (Offline AI Background Remover)',
  }) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final tempFile = File(
        '${tempDir.path}/JQ_Share_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await tempFile.writeAsBytes(pngBytes);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(tempFile.path, mimeType: 'image/png')],
          text: text,
        ),
      );
    } catch (e) {
      debugPrint('Share error: $e');
    }
  }
}
