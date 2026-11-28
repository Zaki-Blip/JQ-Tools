import 'dart:io';
import 'dart:typed_data';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../logging/app_logger.dart';

/// Hasil simpan ke galeri. Pesan sudah ramah pengguna.
class GalleryResult {
  const GalleryResult.success(this.message) : success = true, details = '';

  const GalleryResult.failure(this.message, this.details) : success = false;

  final bool success;
  final String message;
  final String details;
}

/// Error saat berbagi gambar.
class GalleryException implements Exception {
  const GalleryException(this.message, this.details);

  final String message;
  final String details;

  @override
  String toString() => 'GalleryException: $message\n$details';
}

/// Layanan simpan ke galeri dan bagikan, sepenuhnya offline.
abstract final class GalleryService {
  static Future<GalleryResult> saveImageToGallery(
    Uint8List pngBytes, {
    String? filename,
  }) async {
    if (pngBytes.isEmpty) {
      return const GalleryResult.failure(
        'Gambar kosong, tidak ada yang bisa disimpan.',
        'pngBytes.length == 0',
      );
    }

    // `gal` menambahkan ekstensi sendiri, jadi nama tidak boleh berakhiran .png.
    final rawName =
        filename ?? 'JQ_RemoveBg_${DateTime.now().millisecondsSinceEpoch}';
    final name = rawName.replaceFirst(
      RegExp(r'\.png$', caseSensitive: false),
      '',
    );

    try {
      final hasAccess = await Gal.hasAccess();
      if (!hasAccess) {
        final granted = await Gal.requestAccess();
        if (!granted) {
          return GalleryResult.failure(
            await _permissionDeniedMessage(),
            'Gal.requestAccess() mengembalikan false.',
          );
        }
      }

      await Gal.putImageBytes(pngBytes, name: name);
      return const GalleryResult.success('Gambar disimpan ke galeri.');
    } on GalException catch (error) {
      final message = switch (error.type) {
        GalExceptionType.accessDenied =>
          'Izin galeri ditolak. Aktifkan izin Foto/Media untuk JQ\' Tools.',
        GalExceptionType.notEnoughSpace =>
          'Penyimpanan perangkat penuh. Kosongkan ruang lalu coba lagi.',
        GalExceptionType.notSupportedFormat =>
          'Format gambar tidak didukung galeri perangkat.',
        GalExceptionType.unexpected => 'Gagal menyimpan ke galeri. Coba lagi.',
      };
      final details =
          '${error.type.name}: ${error.platformException.message ?? ''}';
      AppLogger.error('Simpan galeri gagal', message, StackTrace.current);
      return GalleryResult.failure(message, details);
    } catch (error, stack) {
      AppLogger.error('Simpan galeri gagal', error, stack);
      return GalleryResult.failure(
        'Gagal menyimpan ke galeri. Coba lagi.',
        '$error\n$stack',
      );
    }
  }

  /// Pesan izin yang sesuai versi Android:
  /// - Android 13+ (SDK 33+): izin "Foto dan video" / Media.
  /// - Android 10–12 (SDK 29–32): izin Media/Storage.
  /// - Android 9 ke bawah (SDK <= 28): izin Penyimpanan.
  static Future<String> _permissionDeniedMessage() async {
    var sdkInt = 0;
    try {
      if (Platform.isAndroid) {
        sdkInt = (await DeviceInfoPlugin().androidInfo).version.sdkInt;
      }
    } catch (error) {
      AppLogger.error('Gagal membaca versi Android', error, StackTrace.current);
    }

    final permissionName = switch (sdkInt) {
      >= 33 => 'Foto dan video',
      >= 29 => 'Foto/Media',
      0 => 'Penyimpanan',
      _ => 'Penyimpanan',
    };

    return 'Izin $permissionName ditolak. Buka Pengaturan Android > Aplikasi > '
        "JQ' Tools > Izin, lalu izinkan $permissionName, kemudian coba simpan "
        'lagi.';
  }

  static Future<void> shareImage(
    Uint8List pngBytes, {
    String text = 'Dibuat dengan JQ\' Tools (Offline AI Background Remover)',
  }) async {
    File? tempFile;
    try {
      if (pngBytes.isEmpty) {
        throw const GalleryException(
          'Gambar kosong, tidak ada yang bisa dibagikan.',
          'pngBytes.length == 0',
        );
      }

      final tempDir = await getTemporaryDirectory();
      tempFile = File(
        '${tempDir.path}/JQ_Share_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await tempFile.writeAsBytes(pngBytes, flush: true);

      if (!await tempFile.exists() || await tempFile.length() == 0) {
        throw const GalleryException(
          'File sementara gagal dibuat. Coba simpan ke galeri.',
          'File temp tidak ada atau kosong setelah writeAsBytes.',
        );
      }

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(tempFile.path, mimeType: 'image/png')],
          text: text,
        ),
      );
    } on GalleryException {
      rethrow;
    } catch (error, stack) {
      AppLogger.error('Bagikan gambar gagal', error, stack);
      throw GalleryException(
        'Gagal membagikan gambar. Coba simpan ke galeri lalu bagikan manual.',
        '$error\n$stack',
      );
    }
  }
}
