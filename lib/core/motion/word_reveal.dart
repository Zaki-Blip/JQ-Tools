import 'package:flutter/material.dart';

/// Memunculkan judul per kata dengan cepat dan subtil saat digulir.
class WordReveal extends StatefulWidget {
  const WordReveal({
    super.key,
    required this.text,
    required this.controller,
    this.style,
    this.spacing = 8.0,
    this.runSpacing = 4.0,
  });

  final String text;
  final ScrollController controller;
  final TextStyle? style;
  final double spacing;
  final double runSpacing;

  @override
  State<WordReveal> createState() => _WordRevealState();
}

class _WordRevealState extends State<WordReveal> {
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
    final height = MediaQuery.sizeOf(context).height;
    if (height <= 0) return 1.0;
    // Cepat: selesai dalam 25% tinggi layar, bukan 40%.
    return ((height * 0.78 - top) / (height * 0.25)).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final words = widget.text.split(' ');

    if (disableAnimations) {
      return Text(widget.text, style: widget.style);
    }

    return RepaintBoundary(
      child: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final progress = _progress();
          return Wrap(
            key: _key,
            spacing: widget.spacing,
            runSpacing: widget.runSpacing,
            children: [
              for (var i = 0; i < words.length; i++)
                _word(words[i], (progress * words.length - i).clamp(0.0, 1.0)),
            ],
          );
        },
      ),
    );
  }

  Widget _word(String word, double t) {
    return Opacity(
      opacity: t,
      child: Transform.translate(
        offset: Offset(0, (1 - t) * 8),
        child: Text(word, style: widget.style),
      ),
    );
  }
}
