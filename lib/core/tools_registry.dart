import 'package:flutter/material.dart';

/// Model metadata untuk setiap tool yang terdaftar di JQ' Tools.
class ToolItem {
  const ToolItem({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.route,
    this.badge,
    this.isAvailable = true,
  });

  final String id;
  final String name;
  final String description;
  final IconData icon;
  final String route;
  final String? badge;
  final bool isAvailable;
}

/// Registry terpusat seluruh tool.
abstract final class ToolsRegistry {
  static const List<ToolItem> tools = [
    ToolItem(
      id: 'remove_bg',
      name: 'AI Remove Background',
      description:
          'Hapus latar foto otomatis dan offline di perangkat. Hasil rapi.',
      icon: Icons.auto_fix_high_outlined,
      route: '/remove-bg',
      badge: 'Offline AI',
      isAvailable: true,
    ),
    ToolItem(
      id: 'compress_image',
      name: 'Kompres Gambar',
      description:
          'Kecilkan ukuran file foto tanpa mengurangi kualitas visual.',
      icon: Icons.compress_rounded,
      route: '/compress',
      badge: 'Segera',
      isAvailable: false,
    ),
    ToolItem(
      id: 'resize_crop',
      name: 'Resize & Potong',
      description: 'Sesuaikan dimensi foto dan rasio aspek pas foto.',
      icon: Icons.crop_rounded,
      route: '/resize',
      badge: 'Segera',
      isAvailable: false,
    ),
    ToolItem(
      id: 'convert_format',
      name: 'Konversi Format',
      description: 'Ubah format gambar antara PNG, JPG, dan WebP.',
      icon: Icons.transform_rounded,
      route: '/convert',
      badge: 'Segera',
      isAvailable: false,
    ),
  ];
}
