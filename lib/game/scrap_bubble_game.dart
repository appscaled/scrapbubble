import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/painting.dart';

import '../ui/palette.dart';
import 'round_engine.dart';

/// Draws the play area: the drifting bubbles, their letters and the
/// floating score texts. All game rules live in [RoundEngine].
class ScrapBubbleGame extends FlameGame {
  ScrapBubbleGame(this.engine);

  final RoundEngine engine;
  final Map<String, TextPainter> _text = {};
  late final List<Offset> _stars = _makeStars();

  @override
  Color backgroundColor() => Palette.background;

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    engine.setArea(size.x, size.y);
  }

  @override
  void update(double dt) {
    super.update(dt);
    engine.tick(dt);
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    _drawBackdrop(canvas);
    for (final s in engine.sets) {
      _drawSet(canvas, s);
    }
    for (final f in engine.floats) {
      _drawFloat(canvas, f);
    }
  }

  List<Offset> _makeStars() {
    final r = Random(7);
    return [for (var i = 0; i < 26; i++) Offset(r.nextDouble(), r.nextDouble())];
  }

  void _drawBackdrop(Canvas canvas) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = Palette.cyan.withValues(alpha: 0.25);
    for (var i = 0; i < _stars.length; i++) {
      final o = _stars[i];
      final drift = (engine.elapsed * (6 + i % 5)) % (size.y + 40);
      final y = (o.dy * size.y - drift) % (size.y + 40) - 20;
      canvas.drawCircle(Offset(o.dx * size.x, y), 3.0 + (i % 4) * 2, paint);
    }
  }

  void _drawSet(Canvas canvas, LetterSet s) {
    final center = Offset(s.x, s.y);
    final r = s.radius;

    final Color color;
    double alpha = 1;
    if (s.holder == Side.you || s.reservedFor == Side.you) {
      color = Palette.lime;
    } else if (s.holder == Side.rival || s.reservedFor == Side.rival) {
      color = Palette.magenta;
      if (s.holder == Side.rival) alpha = 0.55;
    } else {
      color = Palette.cyan;
    }

    // Glow, glassy body, rim and shine.
    canvas.drawCircle(
      center,
      r + 4,
      Paint()
        ..color = color.withValues(alpha: 0.22 * alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.36, -0.44),
          colors: [
            const Color(0x44FFFFFF).withValues(alpha: 0.26 * alpha),
            color.withValues(alpha: 0.05 * alpha),
            color.withValues(alpha: 0.22 * alpha),
          ],
          stops: const [0.0, 0.1, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color.withValues(alpha: 0.9 * alpha),
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r * 0.72),
      pi * 1.08,
      pi * 0.32,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = Color.fromRGBO(255, 255, 255, 0.5 * alpha),
    );

    // The rim becomes the 5-second ring while the set is held.
    if (s.holder != null) {
      final left = 1 - s.heldFor / engine.rules.holdSeconds;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r + 7),
        -pi / 2,
        2 * pi * left,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round
          ..color = color.withValues(alpha: alpha),
      );
    }

    _drawTiles(canvas, s, color, alpha);

    // Labels above the bubble.
    String? label;
    if (s.reservedFor == Side.you) {
      label = 'Yours only · ${s.reserveLeft.toStringAsFixed(1)} s';
    } else if (s.reservedFor == Side.rival) {
      label = "Bolt's priority";
    } else if (s.holder == Side.rival) {
      final left = max(0, engine.rules.holdSeconds - s.heldFor);
      label = 'Bolt has this · ${left.toStringAsFixed(1)} s';
    }
    if (label != null) {
      final tp = _painter(label, 12, s.reservedFor == Side.you ? Palette.background : color,
          weight: FontWeight.w600);
      final w = tp.width + 18;
      final top = s.y - r - 30;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(s.x - w / 2, top, w, 22),
        const Radius.circular(11),
      );
      if (s.reservedFor == Side.you) {
        canvas.drawRRect(rect, Paint()..color = Palette.lime);
      } else {
        canvas.drawRRect(
          rect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = color,
        );
      }
      tp.paint(canvas, Offset(s.x - tp.width / 2, top + 11 - tp.height / 2));
    }
  }

  void _drawTiles(Canvas canvas, LetterSet s, Color color, double alpha) {
    const tile = 32.0, gap = 4.0;
    final n = s.tiles.length;
    final rows = n <= 3 ? [n] : [(n + 1) ~/ 2, n ~/ 2];
    var top = s.y - (rows.length * tile + (rows.length - 1) * gap) / 2;
    var index = 0;
    for (final count in rows) {
      var left = s.x - (count * tile + (count - 1) * gap) / 2;
      for (var i = 0; i < count; i++) {
        final t = s.tiles[index++];
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, tile, tile),
          const Radius.circular(8),
        );
        canvas.drawRRect(rect, Paint()..color = Palette.panel.withValues(alpha: 0.9 * alpha));
        canvas.drawRRect(
          rect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color = color.withValues(alpha: alpha),
        );
        final letter = _painter(t.letter, 16, color.withValues(alpha: alpha), weight: FontWeight.w800);
        letter.paint(canvas, Offset(left + (tile - letter.width) / 2, top + 3));
        final pts = _painter('${t.points}', 9, color.withValues(alpha: 0.85 * alpha));
        pts.paint(canvas, Offset(left + (tile - pts.width) / 2, top + tile - pts.height - 2));
        left += tile + gap;
      }
      top += tile + gap;
    }
  }

  void _drawFloat(Canvas canvas, FloatText f) {
    final t = (f.age / FloatText.life).clamp(0.0, 1.0);
    final color = switch (f.side) {
      Side.you => Palette.lime,
      Side.rival => Palette.magenta,
      null => Palette.cyan,
    };
    final tp = _painter(f.text, f.big ? 20 : 14, color.withValues(alpha: 1 - t), weight: FontWeight.w800);
    final y = f.y - 30 * t;
    tp.paint(canvas, Offset(f.x - tp.width / 2, y - tp.height / 2));
    if (f.big) {
      // A burst ring where the bubble popped.
      canvas.drawCircle(
        Offset(f.x, f.y),
        30 + 70 * t,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * (1 - t)
          ..color = color.withValues(alpha: 0.6 * (1 - t)),
      );
    }
  }

  TextPainter _painter(String text, double size, Color color, {FontWeight weight = FontWeight.w500}) {
    final key = '$text|$size|${color.toARGB32()}|${weight.value}';
    final cached = _text[key];
    if (cached != null) return cached;
    if (_text.length > 400) _text.clear();
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontSize: size, color: color, fontWeight: weight, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    return _text[key] = tp;
  }
}
