import 'package:flutter/material.dart';

import '../../../../core/theme/app_button.dart';
import '../../../../core/theme/app_card.dart';
import '../../../../core/theme/app_colors.dart';

/// Tampilan awal sebelum gambar dipilih.
class RemoveBgEmptyState extends StatelessWidget {
  const RemoveBgEmptyState({
    super.key,
    required this.onPickGallery,
    required this.onPickCamera,
  });

  final VoidCallback onPickGallery;
  final VoidCallback onPickCamera;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.auto_fix_high_rounded,
                  size: 32,
                  color: palette.accent,
                ),
                const SizedBox(height: 16),
                Text(
                  'Hapus latar otomatis',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'Pilih foto, lalu AI di perangkat akan memisahkan objek '
                  'dari latar. Tanpa internet dan tanpa unggah foto.',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: palette.textMuted),
                ),
                const SizedBox(height: 24),
                AppButton(
                  label: 'Pilih dari galeri',
                  icon: Icons.photo_library_outlined,
                  onPressed: onPickGallery,
                  expand: true,
                ),
                const SizedBox(height: 8),
                AppButton(
                  label: 'Ambil dari kamera',
                  icon: Icons.photo_camera_outlined,
                  onPressed: onPickCamera,
                  variant: AppButtonVariant.outlined,
                  expand: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _FeatureRow(
                  icon: Icons.wifi_off_rounded,
                  title: '100% offline',
                  description: 'Foto tidak pernah dikirim ke server mana pun.',
                ),
                const SizedBox(height: 12),
                _FeatureRow(
                  icon: Icons.auto_awesome_outlined,
                  title: 'Tepi rapi',
                  description:
                      'Erosi, blur, dan pembersih noda membuat hasil lebih halus.',
                ),
                const SizedBox(height: 12),
                _FeatureRow(
                  icon: Icons.brush_outlined,
                  title: 'Kuas manual',
                  description:
                      'Hapus atau pulihkan bagian tertentu dengan undo/redo.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: palette.textMuted),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: palette.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
