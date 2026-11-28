import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/router.dart';
import 'core/logging/app_logger.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_provider.dart';

/// Titik masuk aplikasi.
///
/// Semua error yang lolos dari widget tree tetap dicatat dengan tag "JQ" agar
/// bisa dibaca lewat `adb logcat` pada APK rilis.
void main() {
  runZonedGuarded(
    () async {
      // Binding dibuat di dalam zone yang sama dengan runApp agar error saat
      // inisialisasi juga tertangkap.
      WidgetsFlutterBinding.ensureInitialized();
      _installErrorHandlers();

      final prefs = await SharedPreferences.getInstance();
      runApp(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const JqToolsApp(),
        ),
      );
    },
    (error, stack) {
      AppLogger.error('Error tak tertangani di zone', error, stack);
    },
  );
}

void _installErrorHandlers() {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    AppLogger.error(
      'FlutterError: ${details.library}',
      details.exception,
      details.stack ?? StackTrace.current,
    );
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    AppLogger.error('Error platform tak tertangani', error, stack);
    // true = sudah ditangani, jangan hentikan aplikasi.
    return true;
  };
}

/// Root widget aplikasi JQ' Tools.
class JqToolsApp extends ConsumerWidget {
  const JqToolsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: "JQ' Tools",
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: appRouter,
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
            statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
            systemNavigationBarColor: AppColors.of(context).background,
            systemNavigationBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
