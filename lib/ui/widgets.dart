import 'package:material_ui/material_ui.dart';

import '../game/letters.dart';
import 'palette.dart';

/// The Scrap Bubble name, drawn in code: glassy SCRAP tiles over BUBBLE.
class Logo extends StatelessWidget {
  const Logo({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final l in 'SCRAP'.split(''))
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: LetterTile(letter: l, color: Palette.cyan, size: 50),
              ),
          ],
        ),
        const SizedBox(height: 6),
        ShaderMask(
          shaderCallback: (r) => const LinearGradient(
            colors: [Palette.cyan, Palette.lime],
          ).createShader(r),
          child: const Text(
            'BUBBLE',
            style: TextStyle(fontSize: 46, fontWeight: FontWeight.w900, letterSpacing: 4, color: Colors.white),
          ),
        ),
      ],
    );
  }
}

/// A letter tile with its point value underneath.
class LetterTile extends StatelessWidget {
  const LetterTile({
    super.key,
    required this.letter,
    required this.color,
    this.size = 44,
    this.filled = false,
    this.dim = false,
    this.onTap,
  });

  final String letter;
  final Color color;
  final double size;
  final bool filled;
  final bool dim;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final fg = filled ? Palette.background : color;
    final tile = AnimatedOpacity(
      duration: const Duration(milliseconds: 120),
      opacity: dim ? 0.3 : 1,
      child: Container(
        width: size,
        height: size * 1.15,
        decoration: BoxDecoration(
          color: filled ? color : Palette.handTile,
          borderRadius: BorderRadius.circular(size * 0.22),
          border: Border.all(color: color, width: 2),
          boxShadow: filled ? [BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 12)] : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(letter,
                style: TextStyle(fontSize: size * 0.48, fontWeight: FontWeight.w800, color: fg, height: 1)),
            const SizedBox(height: 2),
            Text('${pointsFor(letter)}',
                style: TextStyle(fontSize: size * 0.22, fontWeight: FontWeight.w600, color: fg, height: 1)),
          ],
        ),
      ),
    );
    if (onTap == null) return tile;
    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: tile);
  }
}
