import 'package:go_router/go_router.dart';
import '../features/home/home_screen.dart';
import '../features/remove_bg/presentation/remove_bg_screen.dart';

/// Konfigurasi routing deklaratif aplikasi menggunakan go_router.
final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
    GoRoute(
      path: '/remove-bg',
      builder: (context, state) => const RemoveBgScreen(),
    ),
  ],
);
