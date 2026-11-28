import 'package:flutter/material.dart';

import '../../../../core/motion/press_effect.dart';
import '../../../../core/theme/app_button.dart';
import '../../../../core/theme/app_colors.dart';
import '../remove_bg_provider.dart';
import 'background_palette.dart';
import 'before_after_slider.dart';
import 'brush_toolbar.dart';
import 'mask_editor_canvas.dart';

/// Bagian editor hasil: tab pratinjau/kuas, kanvas, palet latar, dan aksi.
class RemoveBgEditor extends StatelessWidget {
  const RemoveBgEditor({
    super.key,
    required this.state,
    required this.notifier,
    required this.onSave,
    required this.onShare,
  });

  final RemoveBgState state;
  final RemoveBgNotifier notifier;
  final VoidCallback onSave;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    final result = state.result!;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: _TabButton(
                  label: 'Sebelum / sesudah',
                  icon: Icons.compare_rounded,
                  active: state.currentTab == EditorTab.preview,
                  onTap: () => notifier.setTab(EditorTab.preview),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TabButton(
                  label: 'Kuas manual',
                  icon: Icons.brush_outlined,
                  active: state.currentTab == EditorTab.brush,
                  onTap: () => notifier.setTab(EditorTab.brush),
                ),
              ),
            ],
          ),
        ),
        if (state.currentTab == EditorTab.brush)
          BrushToolbar(state: state, notifier: notifier),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: palette.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: RepaintBoundary(
                child: state.currentTab == EditorTab.preview
                    ? BeforeAfterSlider(
                        originalImageBytes: result.originalImageBytes,
                        cutoutImageBytes: result.processedPngBytes,
                        splitRatio: state.comparePosition,
                        onSplitChanged: notifier.setComparePosition,
                        backgroundColor: state.bgColor,
                      )
                    : MaskEditorCanvas(
                        originalImageBytes: result.originalImageBytes,
                        cutoutImageBytes: result.processedPngBytes,
                        imageWidth: result.width,
                        imageHeight: result.height,
                        strokes: state.strokes,
                        activeStroke: state.activeStroke,
                        strokeMode: state.strokeMode,
                        brushRadius: state.brushRadius,
                        onStrokeStart: notifier.startStroke,
                        onStrokeUpdate: notifier.updateStroke,
                        onStrokeEnd: notifier.endStroke,
                        backgroundColor: state.bgColor,
                      ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 8),
          child: BackgroundPalette(
            selectedColor: state.bgColor,
            onColorSelected: notifier.setBackgroundColor,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Simpan',
                  icon: Icons.download_rounded,
                  onPressed: onSave,
                  expand: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppButton(
                  label: 'Bagikan',
                  icon: Icons.share_outlined,
                  onPressed: onShare,
                  variant: AppButtonVariant.outlined,
                  expand: true,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return PressEffect(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: active
              ? palette.accent.withValues(alpha: 0.08)
              : palette.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: active ? palette.accent : palette.border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: active ? palette.accent : palette.textMuted,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: active ? palette.accent : palette.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
