import 'package:flutter/material.dart';

typedef ScrollRevealBuilder =
    Widget Function(BuildContext context, double progress, Widget? child);

/// Menghitung progres posisi widget terhadap viewport (0.0 s.d 1.0)
/// untuk mentransisikan elemen (opacity, offset, scale) saat digulir.
class ScrollReveal extends StatefulWidget {
  const ScrollReveal({
    super.key,
    required this.controller,
    required this.builder,
    this.child,
    this.enterViewportRatio = 0.90,
    this.fullViewportRatio = 0.50,
  });

  final ScrollController controller;
  final ScrollRevealBuilder builder;
  final Widget? child;
  final double enterViewportRatio;
  final double fullViewportRatio;

  @override
  State<ScrollReveal> createState() => _ScrollRevealState();
}

class _ScrollRevealState extends State<ScrollReveal> {
  final _key = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  double _progress() {
    final box = _key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return 1.0;
    final top = box.localToGlobal(Offset.zero).dy;
    final h = MediaQuery.sizeOf(context).height;
    if (h <= 0) return 1.0;

    final enterY = h * widget.enterViewportRatio;
    final fullY = h * widget.fullViewportRatio;
    final span = enterY - fullY;
    if (span <= 0) return 1.0;

    return ((enterY - top) / span).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    if (disableAnimations) {
      return Container(
        key: _key,
        child: widget.builder(context, 1.0, widget.child),
      );
    }

    return RepaintBoundary(
      key: _key,
      child: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final p = _progress();
          return widget.builder(context, p, widget.child);
        },
      ),
    );
  }
}
