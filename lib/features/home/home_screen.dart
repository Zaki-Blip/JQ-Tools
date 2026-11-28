import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/motion/word_reveal.dart';
import '../../core/theme/app_card.dart';
import '../../core/theme/app_colors.dart';
import '../../core/tools_registry.dart';

/// Layar utama: daftar tool dengan tampilan flat dan ringan.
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
    final palette = AppColors.of(context);

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        "JQ' Tools",
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.settings_outlined),
                      tooltip: 'Pengaturan',
                      onPressed: () => context.push('/settings'),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WordReveal(
                      text: 'Alat pintar, cepat, dan offline.',
                      controller: _scrollController,
                      style: Theme.of(context).textTheme.displaySmall,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Semua proses berjalan lokal di HP. Tanpa internet, '
                      'tanpa iklan, dan tanpa unggah foto.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) =>
                      _ToolCard(tool: ToolsRegistry.tools[index]),
                  childCount: ToolsRegistry.tools.length,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                child: Text(
                  'Bebas iklan • Bebas tracking • On-device AI',
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: palette.textMuted),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolCard extends StatelessWidget {
  const _ToolCard({required this.tool});

  final ToolItem tool;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    final available = tool.isAvailable;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        onTap: available ? () => context.push(tool.route) : null,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                tool.icon,
                size: 26,
                color: available ? palette.accent : palette.textMuted,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          tool.name,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: available
                                    ? palette.text
                                    : palette.textMuted,
                              ),
                        ),
                      ),
                      if (tool.badge != null) ...[
                        const SizedBox(width: 8),
                        _Badge(label: tool.badge!, active: available),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tool.description,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: palette.textMuted),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(
                        available ? 'Buka' : 'Segera hadir',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: available ? palette.accent : palette.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (available) ...[
                        const SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 14,
                          color: palette.accent,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.active});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: active
            ? palette.accent.withValues(alpha: 0.08)
            : palette.surfaceMuted,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: active
              ? palette.accent.withValues(alpha: 0.4)
              : palette.border,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: active ? palette.accent : palette.textMuted,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
