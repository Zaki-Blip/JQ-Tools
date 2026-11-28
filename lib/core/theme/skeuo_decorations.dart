import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Utilitas dekorasi skeuomorphism cerah.
/// Menggunakan maksimal 2 BoxShadow untuk menjaga performa di perangkat lama.
abstract final class SkeuoDecorations {
  /// Dekorasi elemen timbul (raised) standar.
  static BoxDecoration raised({
    Color base = AppColors.surface,
    double radius = 20,
    bool isPressed = false,
    bool lowPower = false,
    Border? border,
  }) {
    if (isPressed) {
      // Tampilan tertekan (sedikit inset atau shadow mengecil)
      return BoxDecoration(
        color: base,
        borderRadius: BorderRadius.circular(radius),
        border:
            border ??
            Border.all(
              color: AppColors.borderHighlight.withValues(alpha: 0.5),
              width: 1.2,
            ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadowDarkSubtle,
            offset: const Offset(1, 2),
            blurRadius: 3,
          ),
        ],
      );
    }

    // Tampilan timbul normal
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color.lerp(base, Colors.white, 0.35)!, base],
      ),
      border:
          border ?? Border.all(color: AppColors.borderHighlight, width: 1.2),
      boxShadow: lowPower
          ? const [
              // Shadow tunggal untuk mode hemat
              BoxShadow(
                color: AppColors.shadowDark,
                offset: Offset(2, 3),
                blurRadius: 5,
              ),
            ]
          : const [
              // 2 Shadow: terang di kiri-atas, gelap di kanan-bawah
              BoxShadow(
                color: AppColors.shadowDark,
                offset: Offset(3, 4),
                blurRadius: 8,
              ),
              BoxShadow(
                color: AppColors.shadowLight,
                offset: Offset(-2, -2),
                blurRadius: 5,
              ),
            ],
    );
  }

  /// Dekorasi elemen cekung (inset / depressed).
  static BoxDecoration sunken({
    Color base = const Color(0xFFF0E5D0),
    double radius = 16,
  }) {
    return BoxDecoration(
      color: base,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: Colors.black.withValues(alpha: 0.08),
        width: 1.0,
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x1F000000),
          offset: Offset(1, 1),
          blurRadius: 3,
        ),
      ],
    );
  }
}
