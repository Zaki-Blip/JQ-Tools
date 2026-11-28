import 'dart:isolate';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import '../data/remove_bg_engine.dart';
import '../domain/brush_stroke.dart';
import '../domain/mask_processor.dart';
import '../domain/remove_bg_result.dart';

enum EditorTab { preview, brush }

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
    this.errorMessage,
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
  final String? errorMessage;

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
    String? errorMessage,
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
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class RemoveBgNotifier extends Notifier<RemoveBgState> {
  final ImagePicker _picker = ImagePicker();

  @override
  RemoveBgState build() => const RemoveBgState();

  Future<void> pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 2400,
        maxHeight: 2400,
        imageQuality: 95,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      await processImageBytes(bytes);
    } catch (e) {
      state = state.copyWith(
        errorMessage: 'Gagal mengambil gambar: $e',
        clearError: false,
      );
    }
  }

  Future<void> processImageBytes(Uint8List bytes) async {
    state = state.copyWith(
      isLoading: true,
      loadingMessage: 'Menganalisis gambar dengan AI on-device...',
      clearError: true,
      strokes: const [],
      redoStack: const [],
    );

    try {
      final result = await RemoveBgEngine.processImage(imageBytes: bytes);
      state = state.copyWith(
        isLoading: false,
        result: result,
        currentTab: EditorTab.preview,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Gagal memproses gambar: $e',
      );
    }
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

  // Pengelolaan Goresan Kuas (Undo/Redo riwayat goresan)
  void startStroke(double normX, double normY) {
    final newStroke = BrushStroke(
      mode: state.strokeMode,
      radius: state.brushRadius,
      points: [(normX, normY)],
    );
    state = state.copyWith(activeStroke: newStroke);
  }

  void updateStroke(double normX, double normY) {
    final active = state.activeStroke;
    if (active == null) return;
    active.addPoint(normX, normY);
    // Trigger update UI canvas
    state = state.copyWith(activeStroke: active);
  }

  void endStroke() {
    final active = state.activeStroke;
    if (active == null) return;

    final updatedStrokes = List<BrushStroke>.from(state.strokes)..add(active);
    state = state.copyWith(
      strokes: updatedStrokes,
      redoStack: const [], // Clear redo saat ada goresan baru
      clearActiveStroke: true,
    );
  }

  void undo() {
    if (!state.canUndo) return;
    final lastStroke = state.strokes.last;
    final updatedStrokes = List<BrushStroke>.from(state.strokes)..removeLast();
    final updatedRedo = List<BrushStroke>.from(state.redoStack)
      ..add(lastStroke);
    state = state.copyWith(strokes: updatedStrokes, redoStack: updatedRedo);
  }

  void redo() {
    if (!state.canRedo) return;
    final nextStroke = state.redoStack.last;
    final updatedRedo = List<BrushStroke>.from(state.redoStack)..removeLast();
    final updatedStrokes = List<BrushStroke>.from(state.strokes)
      ..add(nextStroke);
    state = state.copyWith(strokes: updatedStrokes, redoStack: updatedRedo);
  }

  void resetStrokes() {
    state = state.copyWith(
      strokes: const [],
      redoStack: const [],
      clearActiveStroke: true,
    );
  }

  /// Menghasilkan file PNG final berdasarkan mask saat ini + opsi latar belakang.
  /// Berjalan di Isolate terpisah agar tetap mulus.
  Future<Uint8List?> exportFinalPng() async {
    final res = state.result;
    if (res == null) return null;

    final strokes = List<BrushStroke>.from(state.strokes);
    final baseMask = res.alphaMask;
    final origRgba = res.originalRgba;
    final w = res.width;
    final h = res.height;
    final bg = state.bgColor;

    return Isolate.run(() {
      // 1. Render mask gabungan
      final finalMask = renderCompositeMask(
        baseMask: baseMask,
        strokes: strokes,
        width: w,
        height: h,
      );

      // 2. Padukan ke RGBA
      final composed = MaskProcessor.composeRgbaWithMask(
        origRgba,
        finalMask,
        w,
        h,
      );

      final imgObj = img.Image.fromBytes(
        width: w,
        height: h,
        bytes: composed.buffer,
        numChannels: 4,
      );

      // 3. Jika warna latar diatur (bukan transparan)
      if (bg != null) {
        final solidBg = img.Image(width: w, height: h);
        final fillCol = img.ColorRgba8(
          (bg.r * 255).round(),
          (bg.g * 255).round(),
          (bg.b * 255).round(),
          255,
        );
        img.fill(solidBg, color: fillCol);
        img.compositeImage(solidBg, imgObj);
        return Uint8List.fromList(img.encodePng(solidBg));
      }

      return Uint8List.fromList(img.encodePng(imgObj));
    });
  }
}

final removeBgProvider = NotifierProvider<RemoveBgNotifier, RemoveBgState>(
  RemoveBgNotifier.new,
);
