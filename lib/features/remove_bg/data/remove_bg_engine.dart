import 'dart:async';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:onnxruntime/onnxruntime.dart';

import '../domain/mask_processor.dart';
import '../domain/remove_bg_exception.dart';
import '../domain/remove_bg_result.dart';

/// Parameter yang dikirim ke isolate. Semua field harus bisa dikirim antar
/// isolate (hanya byte dan angka).
class _IsolateParams {
  const _IsolateParams({
    required this.imageBytes,
    required this.modelBytes,
    required this.maxDimension,
  });

  final Uint8List imageBytes;
  final Uint8List modelBytes;
  final int maxDimension;
}

/// Pesan pembuka untuk isolate pekerja.
class _IsolateMessage {
  const _IsolateMessage({required this.sendPort, required this.params});

  final SendPort sendPort;
  final _IsolateParams params;
}

class _IsolateSuccess {
  const _IsolateSuccess(this.result);

  final RemoveBgResult result;
}

class _IsolateFailure {
  const _IsolateFailure({
    required this.stage,
    required this.message,
    required this.details,
  });

  final RemoveBgStage stage;
  final String message;
  final String details;
}

/// Pegangan satu proses Remove Background.
///
/// [cancel] mematikan isolate pekerja saat layar ditutup. [result] akan
/// melempar [RemoveBgException] bila proses gagal atau dibatalkan.
class RemoveBgJob {
  RemoveBgJob._(this.result, this._cancel);

  final Future<RemoveBgResult> result;
  final void Function() _cancel;

  void cancel() => _cancel();
}

/// Hasil self-test ringan untuk layar Diagnostik.
class EngineSelfTestResult {
  const EngineSelfTestResult({
    required this.envReady,
    required this.sessionReady,
    required this.inferenceReady,
    required this.postprocessReady,
    this.outputName = '',
    this.outputCount = 0,
    this.error = '',
  });

  final bool envReady;
  final bool sessionReady;
  final bool inferenceReady;
  final bool postprocessReady;
  final String outputName;
  final int outputCount;
  final String error;
}

/// Engine Remove Background on-device.
///
/// Aturan penting:
/// - File model dibaca dari rootBundle HANYA di main isolate, lalu byte-nya
///   dikirim ke isolate pekerja.
/// - Semua decode, inference, dan olah piksel berjalan di isolate.
/// - Objek native ONNX selalu dilepas di `finally`.
abstract final class RemoveBgEngine {
  static const String modelAssetPath = 'assets/models/u2netp.onnx';
  static const int modelInputSize = 320;
  static const int minimumModelBytes = 1024 * 1024;
  static const int defaultMaxDimension = 2048;

  static Uint8List? _cachedModelBytes;

  /// Memuat model dari aset. Hanya boleh dipanggil dari main isolate karena
  /// `rootBundle` tidak tersedia di background isolate.
  static Future<Uint8List> loadModelBytes() async {
    final cached = _cachedModelBytes;
    if (cached != null) return cached;

    try {
      final data = await rootBundle.load(modelAssetPath);
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      _validateModelBytes(bytes);
      _cachedModelBytes = bytes;
      return bytes;
    } on RemoveBgException {
      rethrow;
    } catch (error, stack) {
      throw RemoveBgException.wrap(RemoveBgStage.loadModel, error, stack);
    }
  }

  /// Membuang cache model (dipakai saat diagnostik ingin menguji ulang I/O).
  static void clearModelCache() => _cachedModelBytes = null;

  static void _validateModelBytes(Uint8List bytes) {
    if (bytes.length < minimumModelBytes) {
      throw RemoveBgException(
        stage: RemoveBgStage.loadModel,
        message: 'Model AI tidak lengkap (${bytes.length} byte).',
        details:
            'Ukuran minimal $minimumModelBytes byte. Pasang ulang APK atau '
            'periksa $modelAssetPath.',
      );
    }

    final head = String.fromCharCodes(
      bytes.take(64),
    ).toLowerCase().replaceAll('\u0000', '');
    if (head.startsWith('<') || head.contains('git-lfs')) {
      throw RemoveBgException(
        stage: RemoveBgStage.loadModel,
        message: 'File model AI rusak (bukan file ONNX).',
        details: 'Awal file: ${head.trim()}',
      );
    }
  }

  /// Menjalankan seluruh pipeline di isolate pekerja yang bisa dibatalkan.
  static RemoveBgJob startProcessing({
    required Uint8List imageBytes,
    Uint8List? modelBytes,
    int maxDimension = defaultMaxDimension,
  }) {
    final completer = Completer<RemoveBgResult>();
    final messagePort = ReceivePort();
    final errorPort = ReceivePort();
    final exitPort = ReceivePort();
    Isolate? isolate;
    var finished = false;
    var cancelled = false;

    void closePorts() {
      messagePort.close();
      errorPort.close();
      exitPort.close();
    }

    void fail(RemoveBgException error) {
      if (finished) return;
      finished = true;
      closePorts();
      if (!completer.isCompleted) completer.completeError(error);
    }

    void succeed(RemoveBgResult result) {
      if (finished) return;
      finished = true;
      closePorts();
      if (!completer.isCompleted) completer.complete(result);
    }

    messagePort.listen((message) {
      if (message is _IsolateSuccess) {
        succeed(message.result);
      } else if (message is _IsolateFailure) {
        fail(
          RemoveBgException(
            stage: message.stage,
            message: message.message,
            details: message.details,
          ),
        );
      }
    });

    errorPort.listen((message) {
      // Pesan dari onError selalu [error, stackTrace].
      final list = message as List<Object?>;
      final error = list.isNotEmpty ? list[0] : 'Error isolate tanpa pesan';
      final stack = list.length > 1 && list[1] is StackTrace
          ? list[1] as StackTrace
          : StackTrace.current;
      fail(RemoveBgException.wrap(RemoveBgStage.inference, error!, stack));
    });

    exitPort.listen((_) async {
      // Beri kesempatan pesan hasil terkirim lebih dulu sebelum menyimpulkan
      // isolate mati mendadak (mis. kehabisan memori).
      await Future<void>.delayed(const Duration(milliseconds: 50));
      if (!finished && !cancelled) {
        fail(
          const RemoveBgException(
            stage: RemoveBgStage.inference,
            message:
                'Proses AI berhenti mendadak. Perangkat mungkin kehabisan '
                'memori. Coba foto lain atau tutup aplikasi lain.',
            details:
                'Isolate keluar tanpa mengirim hasil (kemungkinan OOM atau '
                'native crash di ONNX Runtime).',
          ),
        );
      }
    });

    void runSpawn() async {
      try {
        final params = _IsolateParams(
          imageBytes: imageBytes,
          modelBytes: modelBytes ?? await loadModelBytes(),
          maxDimension: maxDimension.clamp(modelInputSize, 4096),
        );
        final spawned = await Isolate.spawn(
          _isolateEntry,
          _IsolateMessage(sendPort: messagePort.sendPort, params: params),
          onError: errorPort.sendPort,
          onExit: exitPort.sendPort,
          errorsAreFatal: true,
        );
        isolate = spawned;
        if (cancelled) spawned.kill(priority: Isolate.immediate);
      } catch (error, stack) {
        // Pertahankan tahap asli (mis. loadModel) agar UI tidak salah lapor.
        fail(
          error is RemoveBgException
              ? error
              : RemoveBgException.wrap(RemoveBgStage.inference, error, stack),
        );
      }
    }

    runSpawn();

    return RemoveBgJob._(completer.future, () {
      if (finished) return;
      cancelled = true;
      finished = true;
      closePorts();
      isolate?.kill(priority: Isolate.immediate);
      if (!completer.isCompleted) {
        completer.completeError(
          const RemoveBgException(
            stage: RemoveBgStage.inference,
            message: 'Proses dibatalkan.',
            details: 'Layar ditutup sebelum proses selesai.',
          ),
        );
      }
    });
  }

  /// Versi ringkas tanpa pembatalan.
  static Future<RemoveBgResult> processImage({
    required Uint8List imageBytes,
    Uint8List? modelBytes,
    int maxDimension = defaultMaxDimension,
  }) {
    if (imageBytes.isEmpty) {
      return Future.error(
        const RemoveBgException(
          stage: RemoveBgStage.decode,
          message: 'File gambar kosong. Pilih foto lain.',
          details: 'imageBytes.length == 0',
        ),
      );
    }
    return startProcessing(
      imageBytes: imageBytes,
      modelBytes: modelBytes,
      maxDimension: maxDimension,
    ).result;
  }

  /// Titik masuk isolate pekerja. Harus top-level agar bisa di-spawn.
  static void _isolateEntry(_IsolateMessage message) async {
    RemoveBgResult? result;
    _IsolateFailure? failure;

    try {
      result = await _processInIsolate(message.params);
    } on RemoveBgException catch (error, stack) {
      failure = _IsolateFailure(
        stage: error.stage,
        message: error.message,
        details: error.details.isEmpty ? '$error\n$stack' : error.details,
      );
    } catch (error, stack) {
      failure = _IsolateFailure(
        stage: RemoveBgStage.inference,
        message: RemoveBgStage.inference.friendlyMessage,
        details: '$error\n$stack',
      );
    }

    // Isolate.exit menjamin pesan terkirim sebelum isolate berhenti.
    Isolate.exit(message.sendPort, failure ?? _IsolateSuccess(result!));
  }

  static Future<RemoveBgResult> _processInIsolate(_IsolateParams params) async {
    // 1. Decode + downscale dengan dart:ui (native, hemat memori).
    final decoded = await _runStageAsync(
      RemoveBgStage.decode,
      () => _decodeImagesAsync(params.imageBytes, params.maxDimension),
    );

    final origW = decoded.width;
    final origH = decoded.height;

    // 2. Preprocess ke tensor NCHW float32.
    final inputFloats = _runStage(
      RemoveBgStage.preprocess,
      () => _preprocessToNchw(decoded.modelRgba),
    );

    // 3. Inference ONNX di isolate ini.
    final rawOutput = _runStage(
      RemoveBgStage.inference,
      () => _runInference(params.modelBytes, inputFloats),
    );

    // 4. Baca output tensor (list bersarang) menjadi Float32List.
    final rawMask = _runStage(
      RemoveBgStage.parseOutput,
      () => MaskProcessor.flattenOutput(
        rawOutput,
        modelInputSize * modelInputSize,
      ),
    );

    // 5. Postprocess mask.
    final alphaMask = _runStage(
      RemoveBgStage.postprocess,
      () => _postprocessMask(rawMask, origW, origH),
    );

    // 6. Compose dan encode PNG.
    final processedPng = _runStage(
      RemoveBgStage.compose,
      () => _composeAndEncode(decoded.originalRgba, alphaMask, origW, origH),
    );

    return RemoveBgResult(
      originalImageBytes: params.imageBytes,
      processedPngBytes: processedPng,
      originalRgba: decoded.originalRgba,
      alphaMask: alphaMask,
      width: origW,
      height: origH,
    );
  }

  /// Membungkus satu tahap agar error selalu punya stage yang jelas.
  /// Error yang sudah bertipe [RemoveBgException] diteruskan apa adanya agar
  /// tahap yang lebih spesifik (mis. createSession) tidak tertimpa.
  static T _runStage<T>(RemoveBgStage stage, T Function() body) {
    try {
      return body();
    } on RemoveBgException {
      rethrow;
    } catch (error, stack) {
      throw RemoveBgException.wrap(stage, error, stack);
    }
  }

  static Future<T> _runStageAsync<T>(
    RemoveBgStage stage,
    Future<T> Function() body,
  ) async {
    try {
      return await body();
    } on RemoveBgException {
      rethrow;
    } catch (error, stack) {
      throw RemoveBgException.wrap(stage, error, stack);
    }
  }

  static Future<_DecodedImages> _decodeImagesAsync(
    Uint8List imageBytes,
    int maxDimension,
  ) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(imageBytes);
    ui.ImageDescriptor? descriptor;
    try {
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      final sourceWidth = descriptor.width;
      final sourceHeight = descriptor.height;
      if (sourceWidth <= 0 || sourceHeight <= 0) {
        throw const FormatException('Dimensi gambar tidak valid.');
      }

      final longestSide = max(sourceWidth, sourceHeight);
      final scale = longestSide > maxDimension
          ? maxDimension / longestSide
          : 1.0;
      final targetWidth = max(1, (sourceWidth * scale).round());
      final targetHeight = max(1, (sourceHeight * scale).round());

      final originalRgba = await _decodeFrame(
        descriptor,
        targetWidth,
        targetHeight,
      );
      final modelRgba = await _decodeFrame(
        descriptor,
        modelInputSize,
        modelInputSize,
      );

      return _DecodedImages(
        width: targetWidth,
        height: targetHeight,
        originalRgba: originalRgba,
        modelRgba: modelRgba,
      );
    } finally {
      descriptor?.dispose();
      buffer.dispose();
    }
  }

  static Future<Uint8List> _decodeFrame(
    ui.ImageDescriptor descriptor,
    int width,
    int height,
  ) async {
    final codec = await descriptor.instantiateCodec(
      targetWidth: width,
      targetHeight: height,
    );
    ui.Image? image;
    try {
      final frame = await codec.getNextFrame();
      image = frame.image;
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null) {
        throw const FormatException('Gagal membaca piksel gambar.');
      }
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      if (bytes.length < width * height * 4) {
        throw const FormatException('Data piksel gambar tidak lengkap.');
      }
      return bytes;
    } finally {
      image?.dispose();
      codec.dispose();
    }
  }

  static Float32List _preprocessToNchw(Uint8List rgba) {
    const pixelCount = modelInputSize * modelInputSize;
    if (rgba.length < pixelCount * 4) {
      throw const FormatException('Data input model tidak lengkap.');
    }

    // U²-Net memakai normalisasi ImageNet, urutan channel RGB (NCHW).
    const meanR = 0.485;
    const meanG = 0.456;
    const meanB = 0.406;
    const stdR = 0.229;
    const stdG = 0.224;
    const stdB = 0.225;

    final input = Float32List(3 * pixelCount);
    for (var i = 0; i < pixelCount; i++) {
      final offset = i * 4;
      final r = rgba[offset] / 255.0;
      final g = rgba[offset + 1] / 255.0;
      final b = rgba[offset + 2] / 255.0;
      input[i] = (r - meanR) / stdR;
      input[pixelCount + i] = (g - meanG) / stdG;
      input[2 * pixelCount + i] = (b - meanB) / stdB;
    }
    return input;
  }

  /// Menjalankan inference lalu mengembalikan nilai output mentah (list
  /// bersarang dari ONNX Runtime). Parsing ke Float32List dilakukan terpisah
  /// agar kegagalannya punya tahap `parseOutput`.
  static Object? _runInference(Uint8List modelBytes, Float32List inputFloats) {
    final env = OrtEnv.instance;
    OrtSessionOptions? sessionOptions;
    OrtSession? session;
    OrtValueTensor? inputTensor;
    OrtRunOptions? runOptions;
    List<OrtValue?>? outputs;
    var sessionReady = false;

    try {
      // Env ONNX bersifat per-isolate: buat di isolate ini, lepas di finally.
      env.init();

      sessionOptions = OrtSessionOptions()
        ..setIntraOpNumThreads(2)
        ..setInterOpNumThreads(1)
        ..setSessionGraphOptimizationLevel(GraphOptimizationLevel.ortEnableAll);

      session = OrtSession.fromBuffer(modelBytes, sessionOptions);
      sessionReady = true;

      // Nama input/output diambil dari model, tidak di-hardcode.
      final inputNames = session.inputNames;
      final outputNames = session.outputNames;
      if (inputNames.isEmpty || outputNames.isEmpty) {
        throw const FormatException('Model tidak punya input/output tensor.');
      }
      final inputName = inputNames.first;
      // Output pertama U²-Net adalah hasil fusi (peta saliency).
      final outputName = outputNames.first;

      inputTensor = OrtValueTensor.createTensorWithDataList(inputFloats, [
        1,
        3,
        modelInputSize,
        modelInputSize,
      ]);
      runOptions = OrtRunOptions();
      outputs = session.run(runOptions, {inputName: inputTensor}, [outputName]);

      if (outputs.isEmpty || outputs.first == null) {
        throw const FormatException('Model tidak mengembalikan hasil.');
      }
      final output = outputs.first;
      if (output is! OrtValueTensor) {
        throw const FormatException('Output model bukan tensor.');
      }

      return output.value;
    } on RemoveBgException {
      rethrow;
    } catch (error, stack) {
      // Sebelum sesi siap, kegagalan berasal dari runtime/model (createSession).
      if (!sessionReady) {
        throw RemoveBgException.wrap(RemoveBgStage.createSession, error, stack);
      }
      rethrow;
    } finally {
      if (outputs != null) {
        for (final value in outputs) {
          value?.release();
        }
      }
      inputTensor?.release();
      runOptions?.release();
      session?.release();
      sessionOptions?.release();
      env.release();
    }
  }

  static Uint8List _postprocessMask(
    Float32List rawMask,
    int width,
    int height,
  ) {
    final normalized = MaskProcessor.normalizeMinMax(rawMask);
    final contrasted = MaskProcessor.applySoftSigmoid(normalized);
    var alpha = MaskProcessor.resizeMaskBilinear(
      contrasted,
      modelInputSize,
      modelInputSize,
      width,
      height,
    );
    alpha = MaskProcessor.erodeAlpha(alpha, width, height, radius: 1);
    alpha = MaskProcessor.blurAlpha(alpha, width, height, radius: 1);
    alpha = MaskProcessor.removeIslands(alpha, width, height);
    return alpha;
  }

  static Uint8List _composeAndEncode(
    Uint8List originalRgba,
    Uint8List alphaMask,
    int width,
    int height,
  ) {
    final composed = MaskProcessor.composeRgbaWithMask(
      originalRgba,
      alphaMask,
      width,
      height,
    );
    final image = img.Image.fromBytes(
      width: width,
      height: height,
      bytes: composed.buffer,
      numChannels: 4,
    );
    return Uint8List.fromList(img.encodePng(image, level: 3));
  }

  /// Self-test untuk layar Diagnostik. Tidak melempar error: hasil tiap tahap
  /// dilaporkan agar pengguna bisa melihat bagian mana yang gagal.
  static Future<EngineSelfTestResult> runSelfTest(Uint8List modelBytes) {
    return Isolate.run(() => _selfTestInIsolate(modelBytes));
  }

  static EngineSelfTestResult _selfTestInIsolate(Uint8List modelBytes) {
    final env = OrtEnv.instance;
    OrtSessionOptions? sessionOptions;
    OrtSession? session;
    OrtValueTensor? inputTensor;
    OrtRunOptions? runOptions;
    List<OrtValue?>? outputs;
    var envReady = false;
    var sessionReady = false;
    var inferenceReady = false;
    var postprocessReady = false;
    var outputName = '';
    var outputCount = 0;
    var error = '';

    try {
      env.init();
      envReady = true;
      sessionOptions = OrtSessionOptions()
        ..setIntraOpNumThreads(2)
        ..setInterOpNumThreads(1);
      session = OrtSession.fromBuffer(modelBytes, sessionOptions);
      sessionReady = true;
      if (session.outputNames.isNotEmpty) {
        outputName = session.outputNames.first;
      }
      if (session.inputNames.isEmpty || session.outputNames.isEmpty) {
        throw const FormatException('Model tidak punya input/output tensor.');
      }

      final dummy = Float32List(3 * modelInputSize * modelInputSize);
      inputTensor = OrtValueTensor.createTensorWithDataList(dummy, [
        1,
        3,
        modelInputSize,
        modelInputSize,
      ]);
      runOptions = OrtRunOptions();
      outputs = session.run(
        runOptions,
        {session.inputNames.first: inputTensor},
        [session.outputNames.first],
      );

      if (outputs.isEmpty || outputs.first is! OrtValueTensor) {
        throw const FormatException('Model tidak mengembalikan tensor.');
      }
      final raw = MaskProcessor.flattenOutput(
        (outputs.first as OrtValueTensor).value,
        modelInputSize * modelInputSize,
      );
      outputCount = raw.length;
      inferenceReady = true;

      final alpha = _postprocessMask(raw, 64, 64);
      postprocessReady = alpha.length == 64 * 64;
    } catch (e) {
      error = e.toString();
    } finally {
      if (outputs != null) {
        for (final value in outputs) {
          value?.release();
        }
      }
      inputTensor?.release();
      runOptions?.release();
      session?.release();
      sessionOptions?.release();
      env.release();
    }

    return EngineSelfTestResult(
      envReady: envReady,
      sessionReady: sessionReady,
      inferenceReady: inferenceReady,
      postprocessReady: postprocessReady,
      outputName: outputName,
      outputCount: outputCount,
      error: error,
    );
  }
}

class _DecodedImages {
  const _DecodedImages({
    required this.width,
    required this.height,
    required this.originalRgba,
    required this.modelRgba,
  });

  final int width;
  final int height;
  final Uint8List originalRgba;
  final Uint8List modelRgba;
}
