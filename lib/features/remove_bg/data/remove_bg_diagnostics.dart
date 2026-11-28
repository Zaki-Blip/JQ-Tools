import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/services.dart';
import 'package:onnxruntime/onnxruntime.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'remove_bg_engine.dart';

/// Satu baris hasil pemeriksaan.
class DiagnosticCheck {
  const DiagnosticCheck({
    required this.label,
    required this.passed,
    required this.detail,
  });

  final String label;
  final bool passed;
  final String detail;
}

/// Kumpulan hasil diagnostik + informasi perangkat.
class DiagnosticReport {
  const DiagnosticReport({required this.checks, required this.deviceInfo});

  final List<DiagnosticCheck> checks;
  final List<String> deviceInfo;

  bool get allPassed => checks.every((check) => check.passed);

  String toText() {
    final buffer = StringBuffer()
      ..writeln("JQ' Tools - Diagnostik Remove Background")
      ..writeln('Waktu: ${DateTime.now().toIso8601String()}')
      ..writeln()
      ..writeln('Pemeriksaan:');
    for (final check in checks) {
      buffer.writeln(
        '- [${check.passed ? 'LULUS' : 'GAGAL'}] ${check.label}: '
        '${check.detail}',
      );
    }
    buffer
      ..writeln()
      ..writeln('Perangkat:');
    for (final line in deviceInfo) {
      buffer.writeln('- $line');
    }
    return buffer.toString();
  }
}

/// Diagnostik mandiri: model, sesi ONNX, inferensi dummy, postprocess, dan
/// informasi perangkat. Semua error ditangkap agar layar tetap bisa menampilkan
/// hasil bagian yang berhasil.
abstract final class RemoveBgDiagnostics {
  static Future<DiagnosticReport> run() async {
    final checks = <DiagnosticCheck>[];
    Uint8List? modelBytes;
    String modelIssue = '';
    bool modelOk = false;

    // 1 & 2. File model + byte model.
    try {
      final data = await rootBundle.load(RemoveBgEngine.modelAssetPath);
      modelBytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      final sizeMb = (modelBytes.length / (1024 * 1024)).toStringAsFixed(2);
      final head = String.fromCharCodes(
        modelBytes.take(64),
      ).toLowerCase().replaceAll('\u0000', '');
      final looksValid =
          modelBytes.length > RemoveBgEngine.minimumModelBytes &&
          !head.startsWith('<') &&
          !head.contains('git-lfs');
      modelOk = looksValid;
      modelIssue = looksValid
          ? '${RemoveBgEngine.modelAssetPath} ($sizeMb MB)'
          : 'Ukuran/format tidak valid ($sizeMb MB). Awal file: '
                '${head.trim()}';
    } catch (error) {
      modelIssue = 'Gagal membaca ${RemoveBgEngine.modelAssetPath}: $error';
    }

    checks.add(
      DiagnosticCheck(
        label: 'File model ada dan ukurannya wajar',
        passed: modelOk,
        detail: modelIssue,
      ),
    );

    if (modelOk) {
      try {
        await RemoveBgEngine.loadModelBytes();
        checks.add(
          const DiagnosticCheck(
            label: 'Byte model bisa dimuat',
            passed: true,
            detail: 'Model berhasil dibaca ke memori (cache aktif).',
          ),
        );
      } catch (error) {
        modelOk = false;
        checks.add(
          DiagnosticCheck(
            label: 'Byte model bisa dimuat',
            passed: false,
            detail: '$error',
          ),
        );
      }
    } else {
      checks.add(
        const DiagnosticCheck(
          label: 'Byte model bisa dimuat',
          passed: false,
          detail: 'Tidak dijalankan karena file model tidak valid.',
        ),
      );
    }

    // 3. Library native ONNX (per ABI).
    String onnxLibrary = 'Tidak diperiksa';
    bool onnxLibraryOk = false;
    try {
      final version = OrtEnv.version;
      onnxLibraryOk = version.isNotEmpty;
      onnxLibrary = 'ONNX Runtime $version';
    } catch (error) {
      onnxLibrary =
          'Library native tidak bisa dimuat: $error. ABI perangkat mungkin '
          'tidak didukung.';
    }
    checks.add(
      DiagnosticCheck(
        label: 'Library native ONNX tersedia',
        passed: onnxLibraryOk,
        detail: onnxLibrary,
      ),
    );

    // Sesi + inferensi + postprocess: satu isolate supaya env ONNX sama.
    if (modelOk && modelBytes != null) {
      try {
        final result = await RemoveBgEngine.runSelfTest(modelBytes);
        checks
          ..add(
            DiagnosticCheck(
              label: 'Sesi model dibuat di isolate',
              passed: result.sessionReady,
              detail: result.sessionReady
                  ? 'Output pertama: ${result.outputName}'
                  : result.error,
            ),
          )
          ..add(
            DiagnosticCheck(
              label: 'Inferensi dummy 320×320',
              passed: result.inferenceReady,
              detail: result.inferenceReady
                  ? '${result.outputCount} nilai mask terbaca.'
                  : result.error,
            ),
          )
          ..add(
            DiagnosticCheck(
              label: 'Postprocess mask',
              passed: result.postprocessReady,
              detail: result.postprocessReady
                  ? 'Normalisasi, resize, erode, blur, dan island removal '
                        'selesai.'
                  : result.error,
            ),
          );
      } catch (error) {
        final message = 'Isolate self-test gagal: $error';
        checks
          ..add(
            DiagnosticCheck(
              label: 'Sesi model dibuat di isolate',
              passed: false,
              detail: message,
            ),
          )
          ..add(
            DiagnosticCheck(
              label: 'Inferensi dummy 320×320',
              passed: false,
              detail: 'Tidak dijalankan karena sesi gagal.',
            ),
          )
          ..add(
            DiagnosticCheck(
              label: 'Postprocess mask',
              passed: false,
              detail: 'Tidak dijalankan karena sesi gagal.',
            ),
          );
      }
    } else {
      checks
        ..add(
          const DiagnosticCheck(
            label: 'Sesi model dibuat di isolate',
            passed: false,
            detail: 'Tidak dijalankan karena model tidak valid.',
          ),
        )
        ..add(
          const DiagnosticCheck(
            label: 'Inferensi dummy 320×320',
            passed: false,
            detail: 'Tidak dijalankan karena model tidak valid.',
          ),
        )
        ..add(
          const DiagnosticCheck(
            label: 'Postprocess mask',
            passed: false,
            detail: 'Tidak dijalankan karena model tidak valid.',
          ),
        );
    }

    // 4. Informasi perangkat.
    final deviceInfo = <String>[];
    var abiLine = 'Tidak diketahui';
    var abiSupported = false;
    try {
      if (Platform.isAndroid) {
        final info = await DeviceInfoPlugin().androidInfo;
        final abis = info.supportedAbis;
        abiLine = abis.isEmpty ? 'Tidak diketahui' : abis.join(', ');
        // onnxruntime 1.4.1 hanya membawa arm64-v8a dan armeabi-v7a.
        abiSupported = abis.any(
          (abi) => abi == 'arm64-v8a' || abi == 'armeabi-v7a',
        );
        deviceInfo
          ..add('ABI: $abiLine')
          ..add('Android: ${info.version.release} (SDK ${info.version.sdkInt})')
          ..add('Perangkat: ${info.manufacturer} ${info.model}');
      } else {
        deviceInfo.add('Sistem: ${Platform.operatingSystem}');
      }
    } catch (error) {
      deviceInfo.add('Info perangkat gagal dibaca: $error');
    }

    checks.add(
      DiagnosticCheck(
        label: 'Arsitektur CPU didukung',
        passed: abiSupported,
        detail: abiSupported
            ? 'ONNX Runtime tersedia untuk $abiLine.'
            : 'ABI $abiLine tidak punya library ONNX. Pakai HP ARM '
                  '(arm64-v8a / armeabi-v7a).',
      ),
    );

    try {
      final package = await PackageInfo.fromPlatform();
      deviceInfo.add(
        'Aplikasi: ${package.version}+${package.buildNumber} '
        '(${package.packageName})',
      );
    } catch (error) {
      deviceInfo.add('Versi aplikasi gagal dibaca: $error');
    }

    return DiagnosticReport(checks: checks, deviceInfo: deviceInfo);
  }
}
