import 'package:flutter/material.dart';

/// Palet warna aplikasi. Hanya satu warna aksen; sisanya netral.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.text,
    required this.textMuted,
    required this.accent,
    required this.onAccent,
    required this.border,
    required this.danger,
    required this.success,
    required this.checkerLight,
    required this.checkerDark,
  });

  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color text;
  final Color textMuted;
  final Color accent;
  final Color onAccent;
  final Color border;
  final Color danger;
  final Color success;
  final Color checkerLight;
  final Color checkerDark;

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? surfaceMuted,
    Color? text,
    Color? textMuted,
    Color? accent,
    Color? onAccent,
    Color? border,
    Color? danger,
    Color? success,
    Color? checkerLight,
    Color? checkerDark,
  }) {
    return AppPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      text: text ?? this.text,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      border: border ?? this.border,
      danger: danger ?? this.danger,
      success: success ?? this.success,
      checkerLight: checkerLight ?? this.checkerLight,
      checkerDark: checkerDark ?? this.checkerDark,
    );
  }

  @override
  AppPalette lerp(covariant AppPalette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceMuted: mix(surfaceMuted, other.surfaceMuted),
      text: mix(text, other.text),
      textMuted: mix(textMuted, other.textMuted),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      border: mix(border, other.border),
      danger: mix(danger, other.danger),
      success: mix(success, other.success),
      checkerLight: mix(checkerLight, other.checkerLight),
      checkerDark: mix(checkerDark, other.checkerDark),
    );
  }
}

/// Token warna terang dan gelap JQ' Tools.
abstract final class AppColors {
  static const AppPalette light = AppPalette(
    background: Color(0xFFFAFAFA),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF3F4F6),
    text: Color(0xFF111827),
    textMuted: Color(0xFF6B7280),
    accent: Color(0xFF2563EB),
    onAccent: Color(0xFFFFFFFF),
    border: Color(0xFFE5E7EB),
    danger: Color(0xFFDC2626),
    success: Color(0xFF15803D),
    checkerLight: Color(0xFFF3F4F6),
    checkerDark: Color(0xFFE5E7EB),
  );

  static const AppPalette dark = AppPalette(
    background: Color(0xFF0F1115),
    surface: Color(0xFF181B20),
    surfaceMuted: Color(0xFF20242B),
    text: Color(0xFFE8EAED),
    textMuted: Color(0xFF9AA0A6),
    accent: Color(0xFF6EA8FE),
    onAccent: Color(0xFF0F1115),
    border: Color(0xFF2A2F36),
    danger: Color(0xFFF87171),
    success: Color(0xFF4ADE80),
    checkerLight: Color(0xFF20242B),
    checkerDark: Color(0xFF2A2F36),
  );

  static AppPalette of(BuildContext context) {
    return Theme.of(context).extension<AppPalette>() ?? light;
  }

  static AppPalette forBrightness(Brightness brightness) {
    return brightness == Brightness.dark ? dark : light;
  }
}
