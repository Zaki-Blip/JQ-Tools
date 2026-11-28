import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_button.dart';
import '../../../../core/theme/app_card.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/remove_bg_exception.dart';

/// Tampilan error yang selalu menyebut tahap gagal dan menyediakan detail.
class RemoveBgErrorState extends StatelessWidget {
  const RemoveBgErrorState({
    super.key,
    required this.error,
    required this.onRetry,
    required this.onPickNew,
  });

  final RemoveBgException error;
  final VoidCallback onRetry;
  final VoidCallback onPickNew;

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: error.toTechnicalDetails()));
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Detail error disalin.')));
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: AppCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.error_outline_rounded, color: palette.danger),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Proses gagal',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: palette.surfaceMuted,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tahap: ${error.stage.label}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: palette.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    error.message,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            AppButton(
              label: 'Coba lagi',
              icon: Icons.refresh_rounded,
              onPressed: onRetry,
              expand: true,
            ),
            const SizedBox(height: 8),
            AppButton(
              label: 'Pilih foto lain',
              icon: Icons.photo_library_outlined,
              onPressed: onPickNew,
              variant: AppButtonVariant.outlined,
              expand: true,
            ),
            const SizedBox(height: 8),
            AppButton(
              label: 'Salin detail error',
              icon: Icons.copy_rounded,
              onPressed: () => _copy(context),
              variant: AppButtonVariant.text,
              expand: true,
            ),
          ],
        ),
      ),
    );
  }
}
