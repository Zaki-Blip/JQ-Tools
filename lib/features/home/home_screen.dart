import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/motion/word_reveal.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/low_power_provider.dart';
import '../../core/theme/skeuo_card.dart';
import '../../core/theme/skeuo_decorations.dart';
import '../../core/theme/skeuo_toggle.dart';
import '../../core/tools_registry.dart';

/// Layar utama JQ' Tools. Menampilkan daftar seluruh tool yang terdaftar
/// dengan gaya skeuomorphism cerah dan animasi native ringan.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lowPower = ref.watch(lowPowerModeProvider);
    final disableAnimations =
        MediaQuery.disableAnimationsOf(context) || lowPower;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(),
          slivers: [
            // Header Bar
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Brand Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: SkeuoDecorations.raised(
                        base: AppColors.surface,
                        radius: 14,
                        lowPower: lowPower,
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.handyman_rounded,
                            size: 18,
                            color: AppColors.primaryDark,
                          ),
                          SizedBox(width: 8),
                          Text(
                            "JQ' TOOLS",
                            style: TextStyle(
                              color: AppColors.textDark,
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Mode Hemat Toggle
                    Row(
                      children: [
                        Text(
                          'Hemat',
                          style: TextStyle(
                            color: lowPower
                                ? AppColors.textDark
                                : AppColors.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 6),
                        SkeuoToggle(
                          value: lowPower,
                          onChanged: (_) =>
                              ref.read(lowPowerModeProvider.notifier).toggle(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Hero Section: Judul per kata (WordReveal)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WordReveal(
                      text: 'Koleksi Alat Pintar Cepat Ringan Offline',
                      controller: _scrollController,
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Semua proses berjalan 100% lokal di HP kamu. Tanpa internet, tanpa biaya, aman & privat.',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Daftar Tool dari ToolsRegistry
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final tool = ToolsRegistry.tools[index];
                  final card = _buildToolCard(tool, lowPower);

                  if (disableAnimations) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: card,
                    );
                  }

                  // Animasi masuk bertingkat (interval 60ms)
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: card
                        .animate()
                        .fadeIn(duration: 350.ms, delay: (index * 60).ms)
                        .slideY(
                          begin: 0.08,
                          end: 0,
                          duration: 350.ms,
                          curve: Curves.easeOutCubic,
                        ),
                  );
                }, childCount: ToolsRegistry.tools.length),
              ),
            ),

            // Footer info
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: SkeuoDecorations.sunken(
                      base: const Color(0xFFEFE4D0),
                      radius: 20,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.shield_outlined,
                          size: 16,
                          color: AppColors.textMuted,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Bebas Iklan • Bebas Tracking • On-Device AI',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToolCard(ToolItem tool, bool lowPower) {
    return SkeuoCard(
      baseColor: AppColors.surface,
      borderRadius: 22,
      padding: const EdgeInsets.all(18),
      onTap: tool.isAvailable ? () => context.push(tool.route) : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon timbul dengan warna aksen
          Container(
            width: 52,
            height: 52,
            decoration: SkeuoDecorations.raised(
              base: tool.accentColor,
              radius: 16,
              lowPower: lowPower,
            ),
            child: Icon(tool.icon, color: AppColors.textDark, size: 28),
          ),
          const SizedBox(width: 16),
          // Deskripsi tool
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tool.name,
                        style: const TextStyle(
                          color: AppColors.textDark,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (tool.badge != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: tool.isAvailable
                              ? AppColors.accentMint
                              : const Color(0xFFDDD2BC),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          tool.badge!,
                          style: const TextStyle(
                            color: AppColors.textDark,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  tool.description,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 10),
                // Indikator tombol Mulai
                Row(
                  children: [
                    Text(
                      tool.isAvailable ? 'Buka Sekarang' : 'Segera Hadir',
                      style: TextStyle(
                        color: tool.isAvailable
                            ? AppColors.primaryDark
                            : AppColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      tool.isAvailable
                          ? Icons.arrow_forward_rounded
                          : Icons.lock_clock_rounded,
                      size: 14,
                      color: tool.isAvailable
                          ? AppColors.primaryDark
                          : AppColors.textMuted,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
