import 'package:flutter/material.dart';

import '../../../../core/theme/app_chip.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_slider.dart';
import '../../domain/brush_stroke.dart';
import '../remove_bg_provider.dart';

/// Toolbar kuas: mode, undo/redo, reset, dan ukuran kuas.
class BrushToolbar extends StatelessWidget {
  const BrushToolbar({super.key, required this.state, required this.notifier});

  final RemoveBgState state;
  final RemoveBgNotifier notifier;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    final isErase = state.strokeMode == StrokeMode.erase;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Column(
        children: [
          Row(
            children: [
              AppChip(
                label: 'Hapus',
                icon: Icons.remove_circle_outline_rounded,
                selected: isErase,
                onTap: () => notifier.setStrokeMode(StrokeMode.erase),
              ),
              const SizedBox(width: 8),
              AppChip(
                label: 'Pulihkan',
                icon: Icons.add_circle_outline_rounded,
                selected: !isErase,
                onTap: () => notifier.setStrokeMode(StrokeMode.restore),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.undo_rounded),
                tooltip: 'Undo',
                onPressed: state.canUndo ? notifier.undo : null,
              ),
              IconButton(
                icon: const Icon(Icons.redo_rounded),
                tooltip: 'Redo',
                onPressed: state.canRedo ? notifier.redo : null,
              ),
              IconButton(
                icon: const Icon(Icons.cleaning_services_outlined),
                tooltip: 'Reset goresan',
                onPressed: state.canUndo ? notifier.resetStrokes : null,
              ),
            ],
          ),
          Row(
            children: [
              Text(
                'Ukuran',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: palette.textMuted),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppSlider(
                  value: state.brushRadius,
                  min: 6,
                  max: 45,
                  onChanged: notifier.setBrushRadius,
                ),
              ),
              SizedBox(
                width: 44,
                child: Text(
                  '${state.brushRadius.round()} px',
                  textAlign: TextAlign.end,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: palette.textMuted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
