import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jq_tools/core/theme/app_colors.dart';
import 'package:jq_tools/core/theme/app_theme.dart';
import 'package:jq_tools/core/theme/theme_mode_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _contrast(Color foreground, Color background) {
  final l1 = foreground.computeLuminance();
  final l2 = background.computeLuminance();
  final lighter = max(l1, l2);
  final darker = min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void _expectReadable(AppPalette palette, String modeName) {
  final pairs = <String, (Color, Color)>{
    'teks / latar': (palette.text, palette.background),
    'teks / permukaan': (palette.text, palette.surface),
    'teks redup / latar': (palette.textMuted, palette.background),
    'teks di atas aksen': (palette.onAccent, palette.accent),
    'aksen / latar': (palette.accent, palette.background),
    'sukses / permukaan': (palette.success, palette.surface),
    'bahaya / permukaan': (palette.danger, palette.surface),
    'sukses / latar': (palette.success, palette.background),
    'bahaya / latar': (palette.danger, palette.background),
  };

  pairs.forEach((label, pair) {
    final ratio = _contrast(pair.$1, pair.$2);
    expect(
      ratio,
      greaterThanOrEqualTo(4.5),
      reason: 'Kontras $modeName "$label" hanya ${ratio.toStringAsFixed(2)}:1',
    );
  });
}

void main() {
  group('Token warna & kontras (Tugas E)', () {
    test('tema terang memenuhi kontras minimal 4.5:1', () {
      _expectReadable(AppColors.light, 'terang');
    });

    test('tema gelap memenuhi kontras minimal 4.5:1', () {
      _expectReadable(AppColors.dark, 'gelap');
    });

    test('nilai token sesuai spesifikasi desain', () {
      expect(AppColors.light.background, const Color(0xFFFAFAFA));
      expect(AppColors.light.surface, const Color(0xFFFFFFFF));
      expect(AppColors.light.text, const Color(0xFF111827));
      expect(AppColors.light.accent, const Color(0xFF2563EB));
      expect(AppColors.light.border, const Color(0xFFE5E7EB));

      expect(AppColors.dark.background, const Color(0xFF0F1115));
      expect(AppColors.dark.surface, const Color(0xFF181B20));
      expect(AppColors.dark.text, const Color(0xFFE8EAED));
      expect(AppColors.dark.accent, const Color(0xFF6EA8FE));
      expect(AppColors.dark.border, const Color(0xFF2A2F36));
    });

    test('AppTheme memakai brightness yang benar', () {
      expect(AppTheme.light().brightness, Brightness.light);
      expect(AppTheme.dark().brightness, Brightness.dark);
      expect(
        AppTheme.light().scaffoldBackgroundColor,
        AppColors.light.background,
      );
      expect(
        AppTheme.dark().scaffoldBackgroundColor,
        AppColors.dark.background,
      );
    });
  });

  group('Logika mode tema (Tugas E)', () {
    test('themeModeFromString memetakan nilai dengan aman', () {
      expect(themeModeFromString('light'), ThemeMode.light);
      expect(themeModeFromString('dark'), ThemeMode.dark);
      expect(themeModeFromString('system'), ThemeMode.system);
      expect(themeModeFromString(null), ThemeMode.system);
      expect(themeModeFromString('ngawur'), ThemeMode.system);
    });

    test('themeModeToString menulis nilai yang bisa dibaca ulang', () {
      for (final mode in ThemeMode.values) {
        expect(themeModeFromString(themeModeToString(mode)), mode);
      }
    });

    testWidgets('pilihan tema tersimpan di SharedPreferences', (tester) async {
      SharedPreferences.setMockInitialValues({themeModeKey: 'dark'});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      expect(container.read(themeModeProvider), ThemeMode.dark);

      await container.read(themeModeProvider.notifier).setMode(ThemeMode.light);
      expect(container.read(themeModeProvider), ThemeMode.light);
      expect(prefs.getString(themeModeKey), 'light');
    });
  });

  group('AppColors.of', () {
    testWidgets('mengembalikan palet sesuai brightness tema', (tester) async {
      late AppPalette captured;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Builder(
            builder: (context) {
              captured = AppColors.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(captured.accent, AppColors.dark.accent);
      expect(captured.background, AppColors.dark.background);
    });
  });
}
