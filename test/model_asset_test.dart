import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Model asset (B1)', () {
    const modelPath = 'assets/models/u2netp.onnx';

    test('file model ada', () {
      expect(
        File(modelPath).existsSync(),
        isTrue,
        reason: 'Letakkan u2netp.onnx di $modelPath',
      );
    });

    test('ukuran model lebih dari 1 MB (bukan file kosong/teks)', () async {
      final file = File(modelPath);
      expect(file.existsSync(), isTrue);
      final length = await file.length();
      expect(length, greaterThan(1024 * 1024));
    });

    test('model bukan halaman HTML atau pointer Git LFS', () async {
      final bytes = await File(modelPath)
          .openRead(0, 128)
          .fold<List<int>>(
            <int>[],
            (previous, chunk) => previous..addAll(chunk),
          );
      final head = String.fromCharCodes(
        bytes,
      ).toLowerCase().replaceAll('\u0000', '');
      expect(head.startsWith('<'), isFalse);
      expect(head.contains('git-lfs'), isFalse);
      // Protobuf ONNX diawali field ir_version (0x08) atau "onnx".
      expect(bytes.first == 0x08 || head.contains('onnx'), isTrue);
    });

    test('model terdaftar di pubspec.yaml', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec.contains('assets/models/'), isTrue);
    });
  });
}
