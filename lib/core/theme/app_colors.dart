import 'package:flutter/material.dart';

/// Design tokens warna skeuomorphism cerah untuk JQ' Tools.
abstract final class AppColors {
  // Latar belakang utama
  static const Color background = Color(0xFFFFF4E0); // Krem hangat
  static const Color surface = Color(0xFFFFFDF9); // Putih krem permukaan
  static const Color surfaceElevated = Color(0xFFFFFFFF);

  // Palet Brand
  static const Color primary = Color(0xFF6EC6FF); // Biru langit cerah
  static const Color primaryDark = Color(0xFF4BA3E3);
  static const Color accentCoral = Color(0xFFFF8A65); // Koral hangat
  static const Color accentMint = Color(0xFF7EE0B5); // Mint segar
  static const Color accentYellow = Color(0xFFFFD54F); // Kuning cerah

  // Tipografi
  static const Color textDark = Color(0xFF2B2B3A); // Teks kontras tinggi
  static const Color textMuted = Color(0xFF6E6E80); // Teks sekunder
  static const Color textLight = Color(0xFFFFFFFF);

  // Bayangan skeuomorphism (maksimal 2 shadow per elemen)
  static const Color shadowDark = Color(0x2E000000); // 18% hitam kanan-bawah
  static const Color shadowDarkSubtle = Color(
    0x1A000000,
  ); // 10% untuk mode hemat
  static const Color shadowLight = Color(0xE6FFFFFF); // 90% putih kiri-atas

  // Highlight & Border
  static const Color borderHighlight = Color(0xB3FFFFFF); // 70% putih
  static const Color borderSubtle = Color(0x332B2B3A); // Garis halus
  static const Color success = Color(0xFF4CAF50);
  static const Color danger = Color(0xFFE53935);
}
