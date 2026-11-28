import 'package:go_router/go_router.dart';

import '../features/home/home_screen.dart';
import '../features/remove_bg/presentation/remove_bg_screen.dart';
import '../features/settings/presentation/diagnostics_screen.dart';
import '../features/settings/presentation/settings_screen.dart';

/// Konfigurasi routing deklaratif aplikasi menggunakan go_router.
final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
    GoRoute(
      path: '/remove-bg',
      builder: (context, state) => const RemoveBgScreen(),
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
      routes: [
        GoRoute(
          path: 'diagnostics',
          builder: (context, state) => const DiagnosticsScreen(),
        ),
      ],
    ),
  ],
);
