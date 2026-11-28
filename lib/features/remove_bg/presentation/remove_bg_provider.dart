import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../../../core/logging/app_logger.dart';
import '../data/remove_bg_engine.dart';
import '../domain/brush_stroke.dart';
import '../domain/mask_processor.dart';
import '../domain/remove_bg_exception.dart';
import '../domain/remove_bg_result.dart';

enum EditorTab { preview, brush }

/// Batas waktu total satu proses AI. Mencegah spinner menggantung selamanya.
const Duration removeBgTimeout = Duration(seconds: 60);

class RemoveBgState {
  const RemoveBgState({
    this.isLoading = false,
    this.loadingMessage = '',
    this.result,
    this.strokes = const [],
    this.redoStack = const [],
    this.activeStroke,
    this.strokeMode = StrokeMode.erase,
    this.brushRadius = 18.0,
    this.comparePosition = 0.5,
    this.bgColor,
    this.currentTab = EditorTab.preview,
    this.error,
  });

  final bool isLoading;
  final String loadingMessage;
  final RemoveBgResult? result;
  final List<BrushStroke> strokes;
  final List<BrushStroke> redoStack;
  final BrushStroke? activeStroke;
  final StrokeMode strokeMode;
  final double brushRadius;
  final double comparePosition;
  final Color? bgColor; // null = transparan
  final EditorTab currentTab;
  final RemoveBgException? error;

  bool get canUndo => strokes.isNotEmpty;
  bool get canRedo => redoStack.isNotEmpty;

  RemoveBgState copyWith({
    bool? isLoading,
    String? loadingMessage,
    RemoveBgResult? result,
    bool clearResult = false,
    List<BrushStroke>? strokes,
    List<BrushStroke>? redoStack,
    BrushStroke? activeStroke,
    bool clearActiveStroke = false,
    StrokeMode? strokeMode,
    double? brushRadius,
    double? comparePosition,
    Color? bgColor,
    bool clearBgColor = false,
    EditorTab? currentTab,
    RemoveBgException? error,
    bool clearError = false,
  }) {
    return RemoveBgState(
      isLoading: isLoading ?? this.isLoading,
      loadingMessage: loadingMessage ?? this.loadingMessage,
      result: clearResult ? null : (result ?? this.result),
      strokes: strokes ?? this.strokes,
      redoStack: redoStack ?? this.redoStack,
      activeStroke: clearActiveStroke
          ? null
          : (activeStroke ?? this.activeStroke),
      strokeMode: strokeMode ?? this.strokeMode,
      brushRadius: brushRadius ?? this.brushRadius,
      comparePosition: comparePosition ?? this.comparePosition,
      bgColor: clearBgColor ? null : (bgColor ?? this.bgColor),
      currentTab: currentTab ?? this.currentTab,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class RemoveBgNotifier extends Notifier<RemoveBgState> {
  final ImagePicker _picker = ImagePicker();

  Uint8List? _lastImageBytes;
  RemoveBgJob? _job;
  Timer? _timeoutTimer;
  bool _running = false;
  bool _disposed = false;

  @override
  RemoveBgState build() {
    ref.onDispose(() {
      _disposed = true;
      _cancelActiveJob();
    });
    return const RemoveBgState();
  }

  Future<void> pickImage(ImageSource source) async {
    if (_running) return;

    final XFile? picked;
    try {
      picked = await _picker.pickImage(
        source: source,
        maxWidth: 2400,
        maxHeight: 2400,
        imageQuality: 95,
        requestFullMetadata: false,
      );
    } on RemoveBgException catch (error, stack) {
      _report(error, stack);
      _setError(error, clearResult: true);
      return;
    } catch (error, stack) {
      final wrapped = RemoveBgException(
        stage: RemoveBgStage.pick,
        message:
            'Tidak bisa membuka pemilih gambar. Periksa izin Foto/Media '
            "untuk JQ' Tools di Pengaturan Android.",
        details: '$error\n$stack',
      );
      _report(wrapped, stack);
      _setError(wrapped, clearResult: true);
      return;
    }

    // Pengguna menutup pemilih tanpa memilih: bukan error.
    if (picked == null) return;

    Uint8List bytes;
    try {
      bytes = await picked.readAsBytes();
    } catch (error, stack) {
      final wrapped = RemoveBgException(
        stage: RemoveBgStage.pick,
        message: 'File foto tidak bisa dibaca. Coba pilih foto lain.',
        details: '${picked.path}\n$error\n$stack',
      );
      _report(wrapped, stack);
      _setError(wrapped, clearResult: true);
      return;
    }

    if (bytes.isEmpty) {
      const error = RemoveBgException(
        stage: RemoveBgStage.pick,
        message: 'File foto kosong (0 byte). Pilih foto lain.',
        details: 'readAsBytes() mengembalikan 0 byte.',
      );
      _setError(error, clearResult: true);
      return;
    }

    try {
      _validatePickedBytes(bytes);
    } on RemoveBgException catch (error, stack) {
      _report(error, stack);
      _setError(error, clearResult: true);
      return;
    }

    await processImageBytes(bytes);
  }

  /// Menolak format yang tidak bisa didekode Flutter dan file yang jauh
  /// melebihi anggaran memori, dengan pesan yang jelas.
  void _validatePickedBytes(Uint8List bytes) {
    const maxBytes = 60 * 1024 * 1024;
    if (bytes.length > maxBytes) {
      throw RemoveBgException(
        stage: RemoveBgStage.decode,
        message:
            'Foto terlalu besar (${(bytes.length / (1024 * 1024)).round()} MB). '
            'Pilih foto lain atau kecilkan dulu.',
        details: 'Batas aman 60 MB.',
      );
    }

    final format = _detectFormat(bytes);
    if (format == _ImageFormat.heic || format == _ImageFormat.avif) {
      throw RemoveBgException(
        stage: RemoveBgStage.decode,
        message:
            'Format ${format.label} belum didukung. Ubah foto ke JPG atau PNG '
            'lalu coba lagi.',
        details:
            'Signature file: ${_asciiSignature(bytes)}. Flutter tidak bisa '
            'mendekode ${format.label} di semua perangkat Android.',
      );
    }
  }

  _ImageFormat _detectFormat(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return _ImageFormat.jpeg;
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return _ImageFormat.png;
    }
    if (bytes.length >= 12 &&
        _matchesAscii(bytes, 0, 'RIFF') &&
        _matchesAscii(bytes, 8, 'WEBP')) {
      return _ImageFormat.webp;
    }
    if (bytes.length >= 4 && _matchesAscii(bytes, 0, 'GIF8')) {
      return _ImageFormat.gif;
    }
    if (bytes.length >= 2 && bytes[0] == 0x42 && bytes[1] == 0x4D) {
      return _ImageFormat.bmp;
    }
    if (bytes.length >= 12 && _matchesAscii(bytes, 4, 'ftyp')) {
      final brand = String.fromCharCodes(bytes.sublist(8, 12));
      if (brand.startsWith('heic') ||
          brand.startsWith('heix') ||
          brand.startsWith('hevc') ||
          brand.startsWith('hevx') ||
          brand.startsWith('mif1') ||
          brand.startsWith('msf1')) {
        return _ImageFormat.heic;
      }
      if (brand.startsWith('avif') || brand.startsWith('avis')) {
        return _ImageFormat.avif;
      }
    }
    return _ImageFormat.unknown;
  }

  bool _matchesAscii(Uint8List bytes, int offset, String ascii) {
    if (bytes.length < offset + ascii.length) return false;
    for (var i = 0; i < ascii.length; i++) {
      if (bytes[offset + i] != ascii.codeUnitAt(i)) return false;
    }
    return true;
  }

  String _asciiSignature(Uint8List bytes) {
    final end = bytes.length < 16 ? bytes.length : 16;
    return bytes
        .sublist(0, end)
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join(' ');
  }

  Future<void> processImageBytes(Uint8List bytes) async {
    if (_running) return;

    _running = true;
    _lastImageBytes = bytes;
    _cancelActiveJob();

    state = state.copyWith(
      isLoading: true,
      loadingMessage: 'Menyiapkan mesin AI...',
      clearError: true,
      clearResult: true,
      strokes: const [],
      redoStack: const [],
      clearActiveStroke: true,
    );

    final job = RemoveBgEngine.startProcessing(imageBytes: bytes);
    _job = job;

    _timeoutTimer = Timer(removeBgTimeout, () {
      if (_disposed) return;
      job.cancel();
      _handleFailure(
        const RemoveBgException(
          stage: RemoveBgStage.inference,
          message: 'Proses AI terlalu lama (lebih dari 60 detik).',
          details:
              'Timeout 60 detik. Perangkat mungkin kehabisan memori atau '
              'model terlalu berat.',
        ),
      );
    });

    try {
      final result = await job.result;
      if (_disposed) return;
      state = state.copyWith(
        isLoading: false,
        result: result,
        currentTab: EditorTab.preview,
        clearError: true,
      );
      AppLogger.info(
        'Remove background selesai: ${result.width}x${result.height}',
      );
    } on RemoveBgException catch (error, stack) {
      if (error.message != 'Proses dibatalkan.') _report(error, stack);
      _handleFailure(error);
    } catch (error, stack) {
      final wrapped = RemoveBgException.wrap(
        RemoveBgStage.inference,
        error,
        stack,
      );
      _report(wrapped, stack);
      _handleFailure(wrapped);
    } finally {
      _timeoutTimer?.cancel();
      _timeoutTimer = null;
      _job = null;
      _running = false;
    }
  }

  void _handleFailure(RemoveBgException error) {
    if (_disposed) return;
    // Pembatalan normal (layar ditutup / timeout sudah ditangani terpisah)
    // tidak perlu ditampilkan sebagai error baru.
    if (error.message == 'Proses dibatalkan.') return;
    state = state.copyWith(isLoading: false, error: error);
  }

  Future<void> retry() async {
    final bytes = _lastImageBytes;
    if (bytes == null) {
      await pickImage(ImageSource.gallery);
      return;
    }
    await processImageBytes(bytes);
  }

  void dismissError() {
    state = state.copyWith(clearError: true);
  }

  /// Dipakai tombol "Batalkan" saat proses berjalan.
  void cancelProcessing() {
    if (!state.isLoading) return;
    _cancelActiveJob();
    _running = false;
    if (_disposed) return;
    state = state.copyWith(isLoading: false, loadingMessage: '');
  }

  void _cancelActiveJob() {
    _timeoutTimer?.cancel();
    _timeoutTimer = null;
    _job?.cancel();
    _job = null;
  }

  void _setError(RemoveBgException error, {bool clearResult = false}) {
    if (_disposed) return;
    state = state.copyWith(
      isLoading: false,
      error: error,
      clearResult: clearResult,
    );
  }

  void _report(RemoveBgException error, StackTrace stack) {
    AppLogger.error(
      'Remove background gagal di ${error.stage.name}',
      error,
      stack,
    );
  }

  void setStrokeMode(StrokeMode mode) {
    state = state.copyWith(strokeMode: mode);
  }

  void setBrushRadius(double radius) {
    state = state.copyWith(brushRadius: radius);
  }

  void setComparePosition(double pos) {
    state = state.copyWith(comparePosition: pos.clamp(0.0, 1.0));
  }

  void setTab(EditorTab tab) {
    state = state.copyWith(currentTab: tab);
  }

  void setBackgroundColor(Color? color) {
    if (color == null) {
      state = state.copyWith(clearBgColor: true);
    } else {
      state = state.copyWith(bgColor: color);
    }
  }

  void startStroke(double normX, double normY, double radiusFraction) {
    state = state.copyWith(
      activeStroke: BrushStroke(
        mode: state.strokeMode,
        radiusFraction: radiusFraction,
        points: [(normX, normY)],
      ),
    );
  }

  void updateStroke(double normX, double normY) {
    final active = state.activeStroke;
    if (active == null) return;
    active.addPoint(normX, normY);
    state = state.copyWith(activeStroke: active);
  }

  void endStroke() {
    final active = state.activeStroke;
    if (active == null) return;
    state = state.copyWith(
      strokes: List<BrushStroke>.from(state.strokes)..add(active),
      redoStack: const [],
      clearActiveStroke: true,
    );
  }

  void undo() {
    if (!state.canUndo) return;
    final lastStroke = state.strokes.last;
    state = state.copyWith(
      strokes: List<BrushStroke>.from(state.strokes)..removeLast(),
      redoStack: List<BrushStroke>.from(state.redoStack)..add(lastStroke),
    );
  }

  void redo() {
    if (!state.canRedo) return;
    final nextStroke = state.redoStack.last;
    state = state.copyWith(
      redoStack: List<BrushStroke>.from(state.redoStack)..removeLast(),
      strokes: List<BrushStroke>.from(state.strokes)..add(nextStroke),
    );
  }

  void resetStrokes() {
    state = state.copyWith(
      strokes: const [],
      redoStack: const [],
      clearActiveStroke: true,
    );
  }

  /// Menghasilkan PNG final. Melempar [RemoveBgException] tahap export agar UI
  /// bisa menampilkan pesan yang jelas.
  Future<Uint8List> exportFinalPng() async {
    final result = state.result;
    if (result == null) {
      throw const RemoveBgException(
        stage: RemoveBgStage.export,
        message: 'Belum ada hasil untuk disimpan.',
        details: 'state.result == null',
      );
    }

    final strokes = List<BrushStroke>.from(state.strokes);
    final baseMask = result.alphaMask;
    final originalRgba = result.originalRgba;
    final width = result.width;
    final height = result.height;
    final background = state.bgColor?.toARGB32();

    try {
      return await Isolate.run(() {
        final mask = renderCompositeMask(
          baseMask: baseMask,
          strokes: strokes,
          width: width,
          height: height,
        );
        final composed = background == null
            ? MaskProcessor.composeRgbaWithMask(
                originalRgba,
                mask,
                width,
                height,
              )
            : MaskProcessor.blendRgbaOnBackground(
                originalRgba,
                mask,
                width,
                height,
                backgroundArgb: background,
              );
        final image = img.Image.fromBytes(
          width: width,
          height: height,
          bytes: composed.buffer,
          numChannels: 4,
        );
        return Uint8List.fromList(img.encodePng(image, level: 6));
      }).timeout(
        const Duration(seconds: 30),
        onTimeout: () => throw const RemoveBgException(
          stage: RemoveBgStage.export,
          message: 'Menyimpan gambar terlalu lama. Coba lagi.',
          details: 'Timeout ekspor 30 detik.',
        ),
      );
    } on RemoveBgException {
      rethrow;
    } catch (error, stack) {
      throw RemoveBgException.wrap(RemoveBgStage.export, error, stack);
    }
  }
}

enum _ImageFormat {
  jpeg('JPG'),
  png('PNG'),
  webp('WEBP'),
  gif('GIF'),
  bmp('BMP'),
  heic('HEIC/HEIF'),
  avif('AVIF'),
  unknown('tak dikenal');

  const _ImageFormat(this.label);

  final String label;
}

final removeBgProvider = NotifierProvider<RemoveBgNotifier, RemoveBgState>(
  RemoveBgNotifier.new,
);
