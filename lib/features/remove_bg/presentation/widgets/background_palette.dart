import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/skeuo_decorations.dart';

/// Opsi pilihan latar belakang foto sebelum ekspor.
class BackgroundOptionItem {
  const BackgroundOptionItem({required this.name, this.color});

  final String name;
  final Color? color; // null = transparan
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
    BackgroundOptionItem(name: 'Transparan', color: null),
    BackgroundOptionItem(name: 'Putih', color: Color(0xFFFFFFFF)),
    BackgroundOptionItem(name: 'Merah Pas Foto', color: Color(0xFFD32F2F)),
    BackgroundOptionItem(name: 'Biru Pas Foto', color: Color(0xFF1976D2)),
    BackgroundOptionItem(name: 'Abu Lembut', color: Color(0xFFECEFF1)),
    BackgroundOptionItem(name: 'Hitam', color: Color(0xFF1E1E24)),
    BackgroundOptionItem(name: 'Kuning Hangat', color: Color(0xFFFFE082)),
    BackgroundOptionItem(name: 'Mint Segar', color: Color(0xFFB2DFDB)),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: options.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final item = options[index];
          final isSelected = selectedColor == item.color;

          return GestureDetector(
            onTap: () => onColorSelected(item.color),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: isSelected
                  ? SkeuoDecorations.raised(base: AppColors.primary, radius: 14)
                  : SkeuoDecorations.sunken(base: Colors.white, radius: 14),
              child: Row(
                children: [
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: item.color ?? Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.black.withValues(alpha: 0.15),
                        width: 1,
                      ),
                    ),
                    child: item.color == null
                        ? const Icon(
                            Icons.grid_view_rounded,
                            size: 14,
                            color: AppColors.textDark,
                          )
                        : null,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    item.name,
                    style: TextStyle(
                      color: AppColors.textDark,
                      fontSize: 12,
                      fontWeight: isSelected
                          ? FontWeight.w800
                          : FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
