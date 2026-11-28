import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/services/gallery_service.dart';
import '../../../core/theme/app_button.dart';
import '../../../core/theme/app_colors.dart';
import '../domain/remove_bg_exception.dart';
import 'remove_bg_provider.dart';
import 'widgets/remove_bg_editor.dart';
import 'widgets/remove_bg_empty_state.dart';
import 'widgets/remove_bg_error_state.dart';

/// Layar AI Remove Background.
class RemoveBgScreen extends ConsumerWidget {
  const RemoveBgScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(removeBgProvider);
    final notifier = ref.read(removeBgProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Hapus Latar'),
        actions: [
          if (state.result != null)
            IconButton(
              icon: const Icon(Icons.add_photo_alternate_outlined),
              tooltip: 'Pilih foto baru',
              onPressed: () => notifier.pickImage(ImageSource.gallery),
            ),
        ],
      ),
      body: SafeArea(child: _buildBody(context, state, notifier)),
    );
  }

  Widget _buildBody(
    BuildContext context,
    RemoveBgState state,
    RemoveBgNotifier notifier,
  ) {
    final error = state.error;
    if (error != null) {
      return RemoveBgErrorState(
        error: error,
        onRetry: notifier.retry,
        onPickNew: () => notifier.pickImage(ImageSource.gallery),
      );
    }
    if (state.isLoading) {
      return _LoadingState(
        message: state.loadingMessage,
        onCancel: notifier.cancelProcessing,
      );
    }
    if (state.result != null) {
      return RemoveBgEditor(
        state: state,
        notifier: notifier,
        onSave: () => _handleSave(context, notifier),
        onShare: () => _handleShare(context, notifier),
      );
    }
    return RemoveBgEmptyState(
      onPickGallery: () => notifier.pickImage(ImageSource.gallery),
      onPickCamera: () => notifier.pickImage(ImageSource.camera),
    );
  }

  Future<void> _handleSave(
    BuildContext context,
    RemoveBgNotifier notifier,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final scheme = Theme.of(context).colorScheme;

    try {
      final bytes = await notifier.exportFinalPng();
      final result = await GalleryService.saveImageToGallery(bytes);
      messenger.showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: result.success ? null : scheme.error,
          action: result.success
              ? null
              : SnackBarAction(
                  label: 'Salin detail',
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: result.details));
                  },
                ),
        ),
      );
    } on RemoveBgException catch (error, stack) {
      AppLogger.error('Ekspor gagal', error, stack);
      _showErrorSnackBar(messenger, scheme.error, error.message, error.details);
    } catch (error, stack) {
      AppLogger.error('Ekspor gagal', error, stack);
      _showErrorSnackBar(
        messenger,
        scheme.error,
        'Gagal menyimpan gambar. Coba lagi.',
        '$error\n$stack',
      );
    }
  }

  Future<void> _handleShare(
    BuildContext context,
    RemoveBgNotifier notifier,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final scheme = Theme.of(context).colorScheme;

    try {
      final bytes = await notifier.exportFinalPng();
      await GalleryService.shareImage(bytes);
    } on RemoveBgException catch (error, stack) {
      AppLogger.error('Bagikan gagal', error, stack);
      _showErrorSnackBar(messenger, scheme.error, error.message, error.details);
    } on GalleryException catch (error, stack) {
      AppLogger.error('Bagikan gagal', error, stack);
      _showErrorSnackBar(messenger, scheme.error, error.message, error.details);
    } catch (error, stack) {
      AppLogger.error('Bagikan gagal', error, stack);
      _showErrorSnackBar(
        messenger,
        scheme.error,
        'Gagal membagikan gambar. Coba simpan ke galeri.',
        '$error\n$stack',
      );
    }
  }

  void _showErrorSnackBar(
    ScaffoldMessengerState messenger,
    Color background,
    String message,
    String details,
  ) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: background,
        duration: const Duration(seconds: 8),
        action: details.isEmpty
            ? null
            : SnackBarAction(
                label: 'Salin detail',
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: details));
                },
              ),
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState({required this.message, required this.onCancel});

  final String message;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(height: 20),
            Text(
              'Memproses di perangkat',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: palette.textMuted),
            ),
            const SizedBox(height: 20),
            AppButton(
              label: 'Batalkan',
              onPressed: onCancel,
              variant: AppButtonVariant.text,
            ),
          ],
        ),
      ),
    );
  }
}
