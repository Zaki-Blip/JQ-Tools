import 'package:flutter/material.dart';

import '../../../../core/theme/app_chip.dart';

/// Satu pilihan warna latar. [color] null berarti transparan.
class BackgroundOptionItem {
  const BackgroundOptionItem({required this.name, this.color});

  final String name;
  final Color? color;
}

class BackgroundPalette extends StatelessWidget {
  const BackgroundPalette({
    super.key,
    required this.selectedColor,
    required this.onColorSelected,
  });

  final Color? selectedColor;
  final ValueChanged<Color?> onColorSelected;

  static const List<BackgroundOptionItem> options = [
    BackgroundOptionItem(name: 'Transparan'),
    BackgroundOptionItem(name: 'Merah', color: Color(0xFFD32F2F)),
    BackgroundOptionItem(name: 'Biru', color: Color(0xFF1976D2)),
    BackgroundOptionItem(name: 'Putih', color: Color(0xFFFFFFFF)),
    BackgroundOptionItem(name: 'Abu', color: Color(0xFF9CA3AF)),
    BackgroundOptionItem(name: 'Hitam', color: Color(0xFF111827)),
    BackgroundOptionItem(name: 'Mint', color: Color(0xFF7EE0B5)),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final item = options[index];
          return AppChip(
            label: item.name,
            selected: selectedColor == item.color,
            onTap: () => onColorSelected(item.color),
            icon: item.color == null ? Icons.grid_view_rounded : null,
            colorDot: item.color,
          );
        },
      ),
    );
  }
}
