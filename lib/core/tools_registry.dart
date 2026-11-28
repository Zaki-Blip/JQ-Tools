import 'package:flutter/material.dart';
import 'theme/app_colors.dart';

/// Model metadata untuk setiap tool yang terdaftar di JQ' Tools.
class ToolItem {
  const ToolItem({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.route,
    required this.accentColor,
    this.badge,
    this.isAvailable = true,
  });

  final String id;
  final String name;
  final String description;
  final IconData icon;
  final String route;
  final Color accentColor;
  final String? badge;
  final bool isAvailable;
}

/// Registry terpusat seluruh tool. Menambah tool baru cukup mendaftarkan
/// entri di daftar ini (sesuai aturan Langkah 14).
abstract final class ToolsRegistry {
  static const List<ToolItem> tools = [
    ToolItem(
      id: 'remove_bg',
      name: 'AI Remove Background',
      description:
          'Hapus latar foto otomatis & offline di perangkat. Hasil halus & rapi.',
      icon: Icons.auto_fix_high_rounded,
      route: '/remove-bg',
      accentColor: AppColors.primary,
      badge: 'OFFLINE AI',
      isAvailable: true,
    ),
    // Tool masa depan (siap diperluas sesuai Langkah 14)
    ToolItem(
      id: 'compress_image',
      name: 'Kompres Gambar',
      description:
          'Kecilkan ukuran file foto tanpa mengurangi kualitas visual.',
      icon: Icons.compress_rounded,
      route: '/compress',
      accentColor: AppColors.accentCoral,
      badge: 'SEGERA',
      isAvailable: false,
    ),
    ToolItem(
      id: 'resize_crop',
      name: 'Resize & Potong',
      description: 'Sesuaikan dimensi foto dan rasio aspek pas foto.',
      icon: Icons.crop_rounded,
      route: '/resize',
      accentColor: AppColors.accentMint,
      badge: 'SEGERA',
      isAvailable: false,
    ),
    ToolItem(
      id: 'convert_format',
      name: 'Konversi Format',
      description:
          'Ubah format gambar antara PNG, JPG, dan WebP secara instan.',
      icon: Icons.transform_rounded,
      route: '/convert',
      accentColor: AppColors.accentYellow,
      badge: 'SEGERA',
      isAvailable: false,
    ),
  ];
}
