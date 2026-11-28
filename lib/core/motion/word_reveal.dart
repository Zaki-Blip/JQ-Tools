import 'package:flutter/material.dart';

/// Memunculkan kata satu per satu seiring pengguna melakukan scroll.
/// Pengganti native yang sangat ringan untuk GSAP ScrollTrigger.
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
    // Hitung ulang setelah frame pertama agar kata yang langsung tampak
    // di layar terlihat tanpa harus menunggu pengguna mulai scroll.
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
    // 0 saat judul baru masuk dari bawah (85% layar), 1 saat tiba di ±45% layar
    return ((h * 0.85 - top) / (h * 0.40)).clamp(0.0, 1.0);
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
          final p = _progress();
          return Wrap(
            key: _key,
            spacing: widget.spacing,
            runSpacing: widget.runSpacing,
            children: [
              for (var i = 0; i < words.length; i++)
                _word(words[i], (p * words.length - i).clamp(0.0, 1.0)),
            ],
          );
        },
      ),
    );
  }

  Widget _word(String w, double t) => Opacity(
    opacity: t,
    child: Transform.translate(
      offset: Offset(0, (1 - t) * 16),
      child: Text(w, style: widget.style),
    ),
  );
}
