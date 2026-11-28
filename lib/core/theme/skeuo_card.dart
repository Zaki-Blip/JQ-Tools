import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../motion/press_effect.dart';
import 'app_colors.dart';
import 'low_power_provider.dart';
import 'skeuo_decorations.dart';

/// Kartu bergaya skeuomorphism dengan bayangan 2 lapis dan gradasi lembut.
class SkeuoCard extends ConsumerWidget {
  const SkeuoCard({
    super.key,
    required this.child,
    this.baseColor = AppColors.surface,
    this.borderRadius = 22,
    this.padding = const EdgeInsets.all(18),
    this.margin,
    this.onTap,
    this.border,
  });

  final Widget child;
  final Color baseColor;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Border? border;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lowPower = ref.watch(lowPowerModeProvider);

    Widget content = Container(
      margin: margin,
      padding: padding,
      decoration: SkeuoDecorations.raised(
        base: baseColor,
        radius: borderRadius,
        lowPower: lowPower,
        border: border,
      ),
      child: child,
    );

    if (onTap != null) {
      content = PressEffect(onTap: onTap, child: content);
    }

    return content;
  }
}
