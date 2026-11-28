import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/motion/press_effect.dart';
import '../../../core/services/gallery_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/low_power_provider.dart';
import '../../../core/theme/skeuo_button.dart';
import '../../../core/theme/skeuo_card.dart';
import '../../../core/theme/skeuo_decorations.dart';
import '../../../core/theme/skeuo_slider.dart';
import '../domain/brush_stroke.dart';
import 'remove_bg_provider.dart';
import 'widgets/background_palette.dart';
import 'widgets/before_after_slider.dart';
import 'widgets/mask_editor_canvas.dart';

/// Layar utama fitur AI Remove Background.
class RemoveBgScreen extends ConsumerWidget {
  const RemoveBgScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(removeBgProvider);
    final notifier = ref.read(removeBgProvider.notifier);
    final lowPower = ref.watch(lowPowerModeProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => context.pop(),
        ),
        title: const Text('AI Remove Background'),
        actions: [
          if (state.result != null)
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Pilih Foto Baru',
              onPressed: () => notifier.pickImage(ImageSource.gallery),
            ),
        ],
      ),
      body: SafeArea(
        child: state.isLoading
            ? _buildLoadingState(state.loadingMessage, lowPower)
            : (state.result == null
                  ? _buildEmptyState(context, notifier, lowPower)
                  : _buildEditorState(context, ref, state, notifier, lowPower)),
      ),
    );
  }

  /// Tampilan saat AI sedang memproses di Isolate
  Widget _buildLoadingState(String message, bool lowPower) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: SkeuoCard(
          borderRadius: 24,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 48,
                height: 48,
                child: CircularProgressIndicator(
                  strokeWidth: 3.5,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Memproses di Perangkat...',
                style: TextStyle(
                  color: AppColors.textDark,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Tampilan awal untuk memilih gambar dari galeri atau kamera
  Widget _buildEmptyState(
    BuildContext context,
    RemoveBgNotifier notifier,
    bool lowPower,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          const SizedBox(height: 16),
          // Kartu Dropzone
          SkeuoCard(
            borderRadius: 24,
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: SkeuoDecorations.raised(
                    base: AppColors.primary,
                    radius: 24,
                    lowPower: lowPower,
                  ),
                  child: const Icon(
                    Icons.add_photo_alternate_rounded,
                    size: 40,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Pilih Foto untuk Dihapus Latarnya',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textDark,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'AI otomatis mendeteksi objek & menghaluskan tepian foto tanpa halo.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 28),
                Row(
                  children: [
                    Expanded(
                      child: SkeuoButton(
                        onPressed: () =>
                            notifier.pickImage(ImageSource.gallery),
                        text: 'Galeri',
                        icon: const Icon(Icons.photo_library_rounded, size: 18),
                        baseColor: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: SkeuoButton(
                        onPressed: () => notifier.pickImage(ImageSource.camera),
                        text: 'Kamera',
                        icon: const Icon(Icons.camera_alt_rounded, size: 18),
                        baseColor: AppColors.accentMint,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          // Info Fitur Unggulan
          Container(
            padding: const EdgeInsets.all(18),
            decoration: SkeuoDecorations.sunken(
              base: const Color(0xFFF3E8D4),
              radius: 18,
            ),
            child: const Column(
              children: [
                _FeatureRow(
                  icon: Icons.offline_bolt_rounded,
                  title: '100% Offline di HP',
                  desc: 'Foto kamu tidak pernah diunggah ke internet manapun.',
                ),
                Divider(height: 20, color: Color(0x1F2B2B3A)),
                _FeatureRow(
                  icon: Icons.auto_awesome_rounded,
                  title: 'Tepi Halus & Rapi',
                  desc: 'Erosi otomatis membuang halo warna latar asli.',
                ),
                Divider(height: 20, color: Color(0x1F2B2B3A)),
                _FeatureRow(
                  icon: Icons.brush_rounded,
                  title: 'Kuas Hapus/Pulihkan',
                  desc: 'Rapikan manual dengan riwayat goresan hemat memori.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Tampilan Editor saat gambar sudah diproses
  Widget _buildEditorState(
    BuildContext context,
    WidgetRef ref,
    RemoveBgState state,
    RemoveBgNotifier notifier,
    bool lowPower,
  ) {
    final result = state.result!;

    return Column(
      children: [
        // Tab Navigasi Mode (Sebelum/Sesudah vs Kuas Manual)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: _buildTabButton(
                  title: 'Sebelum / Sesudah',
                  icon: Icons.compare_rounded,
                  isActive: state.currentTab == EditorTab.preview,
                  onTap: () => notifier.setTab(EditorTab.preview),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTabButton(
                  title: 'Kuas Manual',
                  icon: Icons.brush_rounded,
                  isActive: state.currentTab == EditorTab.brush,
                  onTap: () => notifier.setTab(EditorTab.brush),
                ),
              ),
            ],
          ),
        ),

        // Toolbar Kuas jika di Tab Kuas Manual
        if (state.currentTab == EditorTab.brush)
          _buildBrushToolbar(context, state, notifier, lowPower),

        // Kanvas Utama (Gambar & Interaksi)
        Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.borderSubtle.withValues(alpha: 0.1),
                width: 1.5,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1A000000),
                  offset: Offset(0, 4),
                  blurRadius: 10,
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: state.currentTab == EditorTab.preview
                ? BeforeAfterSlider(
                    originalImageBytes: result.originalImageBytes,
                    cutoutImageBytes: result.processedPngBytes,
                    splitRatio: state.comparePosition,
                    onSplitChanged: notifier.setComparePosition,
                    backgroundColor: state.bgColor,
                  )
                : MaskEditorCanvas(
                    originalImageBytes: result.originalImageBytes,
                    cutoutImageBytes: result.processedPngBytes,
                    strokes: state.strokes,
                    activeStroke: state.activeStroke,
                    strokeMode: state.strokeMode,
                    brushRadius: state.brushRadius,
                    onStrokeStart: notifier.startStroke,
                    onStrokeUpdate: notifier.updateStroke,
                    onStrokeEnd: notifier.endStroke,
                    backgroundColor: state.bgColor,
                  ),
          ),
        ),

        // Palet Pilihan Latar Belakang
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 8),
          child: BackgroundPalette(
            selectedColor: state.bgColor,
            onColorSelected: notifier.setBackgroundColor,
          ),
        ),

        // Action Bar Bawah (Simpan & Bagikan)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: SkeuoButton(
                  onPressed: () => _handleSave(context, notifier),
                  text: 'Simpan Galeri',
                  icon: const Icon(Icons.download_rounded, size: 18),
                  baseColor: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SkeuoButton(
                  onPressed: () => _handleShare(notifier),
                  text: 'Bagikan',
                  icon: const Icon(Icons.share_rounded, size: 18),
                  baseColor: AppColors.accentCoral,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTabButton({
    required String title,
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return PressEffect(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: isActive
            ? SkeuoDecorations.raised(base: AppColors.primary, radius: 14)
            : SkeuoDecorations.sunken(
                base: const Color(0xFFE8DDCA),
                radius: 14,
              ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: AppColors.textDark),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                color: AppColors.textDark,
                fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBrushToolbar(
    BuildContext context,
    RemoveBgState state,
    RemoveBgNotifier notifier,
    bool lowPower,
  ) {
    final isErase = state.strokeMode == StrokeMode.erase;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        children: [
          Row(
            children: [
              // Tombol Mode Hapus
              Expanded(
                child: PressEffect(
                  onTap: () => notifier.setStrokeMode(StrokeMode.erase),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: isErase
                        ? SkeuoDecorations.raised(
                            base: AppColors.accentCoral,
                            radius: 12,
                          )
                        : SkeuoDecorations.sunken(
                            base: const Color(0xFFE8DDCA),
                            radius: 12,
                          ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.remove_circle_outline_rounded,
                          size: 16,
                          color: AppColors.textDark,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Hapus',
                          style: TextStyle(
                            color: AppColors.textDark,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Tombol Mode Pulihkan
              Expanded(
                child: PressEffect(
                  onTap: () => notifier.setStrokeMode(StrokeMode.restore),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: !isErase
                        ? SkeuoDecorations.raised(
                            base: AppColors.accentMint,
                            radius: 12,
                          )
                        : SkeuoDecorations.sunken(
                            base: const Color(0xFFE8DDCA),
                            radius: 12,
                          ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_circle_outline_rounded,
                          size: 16,
                          color: AppColors.textDark,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Pulihkan',
                          style: TextStyle(
                            color: AppColors.textDark,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Undo
              IconButton(
                icon: const Icon(Icons.undo_rounded),
                tooltip: 'Undo',
                onPressed: state.canUndo ? notifier.undo : null,
              ),
              // Redo
              IconButton(
                icon: const Icon(Icons.redo_rounded),
                tooltip: 'Redo',
                onPressed: state.canRedo ? notifier.redo : null,
              ),
              // Reset
              IconButton(
                icon: const Icon(Icons.cleaning_services_rounded),
                tooltip: 'Reset Goresan',
                onPressed: state.canUndo ? notifier.resetStrokes : null,
              ),
            ],
          ),
          const SizedBox(height: 4),
          // Pengatur Ukuran Kuas
          Row(
            children: [
              const Text(
                'Ukuran:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SkeuoSlider(
                  value: state.brushRadius,
                  min: 6.0,
                  max: 45.0,
                  onChanged: notifier.setBrushRadius,
                  activeColor: isErase
                      ? AppColors.accentCoral
                      : AppColors.accentMint,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${state.brushRadius.round()} px',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _handleSave(
    BuildContext context,
    RemoveBgNotifier notifier,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final pngBytes = await notifier.exportFinalPng();
    if (pngBytes == null) return;

    final success = await GalleryService.saveImageToGallery(pngBytes);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Gambar berhasil disimpan ke Galeri!'
              : 'Gagal menyimpan ke galeri. Periksa izin penyimpanan.',
        ),
        backgroundColor: success ? AppColors.textDark : AppColors.danger,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleShare(RemoveBgNotifier notifier) async {
    final pngBytes = await notifier.exportFinalPng();
    if (pngBytes == null) return;
    await GalleryService.shareImage(pngBytes);
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.desc,
  });

  final IconData icon;
  final String title;
  final String desc;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.primaryDark),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.textDark,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
