import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_button.dart';
import '../../../core/theme/app_card.dart';
import '../../../core/theme/app_colors.dart';
import '../../remove_bg/data/remove_bg_diagnostics.dart';

/// Layar diagnostik mandiri untuk memeriksa mesin Remove Background.
///
/// Hasilnya bisa disalin dan dikirim ke pengembang jika fitur masih gagal.
class DiagnosticsScreen extends StatefulWidget {
  const DiagnosticsScreen({super.key});

  @override
  State<DiagnosticsScreen> createState() => _DiagnosticsScreenState();
}

class _DiagnosticsScreenState extends State<DiagnosticsScreen> {
  late Future<DiagnosticReport> _future;

  @override
  void initState() {
    super.initState();
    _future = RemoveBgDiagnostics.run();
  }

  void _rerun() {
    setState(() {
      _future = RemoveBgDiagnostics.run();
    });
  }

  Future<void> _copy(DiagnosticReport report) async {
    await Clipboard.setData(ClipboardData(text: report.toText()));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Hasil diagnostik disalin.')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Diagnostik'),
      ),
      body: FutureBuilder<DiagnosticReport>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 36,
                      height: 36,
                      child: CircularProgressIndicator(strokeWidth: 3),
                    ),
                    SizedBox(height: 16),
                    Text('Memeriksa mesin AI di perangkat...'),
                  ],
                ),
              ),
            );
          }

          if (snapshot.hasError || snapshot.data == null) {
            return _UnexpectedError(
              message: '${snapshot.error ?? 'Hasil diagnostik kosong.'}',
              onRetry: _rerun,
            );
          }

          return _ReportView(
            report: snapshot.data!,
            onRerun: _rerun,
            onCopy: () => _copy(snapshot.data!),
          );
        },
      ),
    );
  }
}

class _ReportView extends StatelessWidget {
  const _ReportView({
    required this.report,
    required this.onRerun,
    required this.onCopy,
  });

  final DiagnosticReport report;
  final VoidCallback onRerun;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    final allPassed = report.allPassed;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        AppCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                allPassed
                    ? Icons.check_circle_outline_rounded
                    : Icons.error_outline_rounded,
                color: allPassed ? palette.success : palette.danger,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      allPassed ? 'Semua pemeriksaan lulus' : 'Ada yang gagal',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      allPassed
                          ? 'Mesin AI siap dipakai di perangkat ini.'
                          : 'Lihat baris bertanda gagal, lalu salin hasil ini '
                                'dan kirim ke pengembang.',
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: palette.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _SectionTitle('Pemeriksaan'),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < report.checks.length; i++) ...[
                if (i > 0) Divider(height: 1, color: palette.border),
                _CheckRow(check: report.checks[i]),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        _SectionTitle('Perangkat'),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < report.deviceInfo.length; i++) ...[
                if (i > 0) Divider(height: 1, color: palette.border),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          report.deviceInfo[i],
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        AppButton(
          label: 'Salin hasil diagnostik',
          icon: Icons.copy_rounded,
          onPressed: onCopy,
          expand: true,
        ),
        const SizedBox(height: 8),
        AppButton(
          label: 'Jalankan ulang',
          icon: Icons.refresh_rounded,
          onPressed: onRerun,
          variant: AppButtonVariant.outlined,
          expand: true,
        ),
      ],
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({required this.check});

  final DiagnosticCheck check;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            check.passed
                ? Icons.check_circle_outline_rounded
                : Icons.cancel_outlined,
            size: 20,
            color: check.passed ? palette.success : palette.danger,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        check.label,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      check.passed ? 'Lulus' : 'Gagal',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: check.passed ? palette.success : palette.danger,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  check.detail,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: palette.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: AppColors.of(context).textMuted,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _UnexpectedError extends StatelessWidget {
  const _UnexpectedError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline_rounded, color: palette.danger),
            const SizedBox(height: 12),
            Text(
              'Diagnostik gagal dijalankan',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: palette.textMuted),
            ),
            const SizedBox(height: 16),
            AppButton(
              label: 'Jalankan ulang',
              icon: Icons.refresh_rounded,
              onPressed: onRetry,
              expand: true,
            ),
          ],
        ),
      ),
    );
  }
}
