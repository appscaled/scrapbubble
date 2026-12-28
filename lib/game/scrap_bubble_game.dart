import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/animation.dart';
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
    for (final p in engine.pops) {
      _drawPop(canvas, p);
    }
    for (final f in engine.floats) {
      _drawFloat(canvas, f);
    }
  }

  List<Offset> _makeStars() {
    final r = Random(7);
    return [for (var i = 0; i < 26; i++) Offset(r.nextDouble(), r.nextDouble())];
  }

  // ---------------------------------------------------------------- backdrop
  //
  // A sea scene that follows the round clock: bright day with the sun and a
  // boat on the surface, people diving off it, then golden light, sunset and
  // night as the round runs out.

  /// Round progress points for the colour keyframes: day, golden, sunset, night.
  static const _stops = [0.0, 0.45, 0.75, 1.0];
  static const _skyTop = [Color(0xFF5DBBF5), Color(0xFF7FA8DE), Color(0xFF3A3C86), Color(0xFF070A1C)];
  static const _skyLow = [Color(0xFFBFE9FF), Color(0xFFFFD49A), Color(0xFFFF8A5B), Color(0xFF1A1F45)];
  static const _seaTop = [Color(0xFF29B6DC), Color(0xFF2398B8), Color(0xFF1C5F86), Color(0xFF0F2142)];
  static const _seaLow = [Color(0xFF0A5C8A), Color(0xFF0A4A75), Color(0xFF0B2A50), Palette.background];

  Color _at(List<Color> keys, double p) {
    for (var i = 1; i < _stops.length; i++) {
      if (p <= _stops[i]) {
        final t = (p - _stops[i - 1]) / (_stops[i] - _stops[i - 1]);
        return Color.lerp(keys[i - 1], keys[i], t)!;
      }
    }
    return keys.last;
  }

  /// Height of the sky strip; the water's surface is just below it.
  double get _surface => max(48.0, size.y * 0.13);

  double _waveY(double x) => _surface + sin(x * 0.045 + engine.elapsed * 1.6) * 2.5;

  void _drawBackdrop(Canvas canvas) {
    final p = engine.progress;
    final w = size.x, h = size.y, s = _surface;
    final night = ((p - 0.7) / 0.3).clamp(0.0, 1.0);

    // Sky.
    final sky = Rect.fromLTWH(0, 0, w, s + 6);
    canvas.drawRect(
      sky,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_at(_skyTop, p), _at(_skyLow, p)],
        ).createShader(sky),
    );

    // Stars and moon come out at night.
    if (night > 0) {
      final star = Paint()..color = Palette.text.withValues(alpha: 0.8 * night);
      for (var i = 0; i < 14; i++) {
        final o = _stars[i];
        canvas.drawCircle(Offset(o.dx * w, 4 + o.dy * (s - 14)), i % 3 == 0 ? 1.4 : 0.9, star);
      }
      final moon = Offset(w * 0.22, s * 0.42);
      canvas.drawCircle(moon, s * 0.2, Paint()..color = const Color(0xFFF4F1DE).withValues(alpha: night));
      canvas.drawCircle(moon + Offset(s * 0.08, -s * 0.04), s * 0.17,
          Paint()..color = _at(_skyTop, p).withValues(alpha: night));
    }

    // The sun crosses the sky, turns orange and sets behind the sea.
    if (p < 0.85) {
      final u = p / 0.8;
      final sun = Offset(w * (0.18 + 0.62 * u), s * (0.42 + 0.85 * u * u));
      final r = s * 0.22;
      final color = Color.lerp(const Color(0xFFFFE45C), const Color(0xFFFF7A3D), u.clamp(0.0, 1.0))!;
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(0, 0, w, s));
      canvas.drawCircle(sun, r * 1.9,
          Paint()
            ..color = color.withValues(alpha: 0.28)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12));
      canvas.drawCircle(sun, r, Paint()..color = color);
      canvas.restore();
    }

    // Sea, with a moving wave line for its surface.
    final sea = Path()..moveTo(0, _waveY(0));
    for (var x = 0.0; x <= w; x += 8) {
      sea.lineTo(x, _waveY(x));
    }
    sea
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      sea,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_at(_seaTop, p), _at(_seaLow, p)],
        ).createShader(Rect.fromLTWH(0, s, w, h - s)),
    );

    // Sunlight rays under the surface, fading towards night.
    final rays = (1 - p / 0.8).clamp(0.0, 1.0);
    if (rays > 0) {
      final ray = Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.07 * rays);
      for (var i = 0; i < 4; i++) {
        final x = w * (0.12 + i * 0.26) + sin(engine.elapsed * 0.3 + i) * 14;
        canvas.drawPath(
          Path()
            ..moveTo(x - 10, s)
            ..lineTo(x + 18, s)
            ..lineTo(x + 70, h * 0.85)
            ..lineTo(x + 10, h * 0.85)
            ..close(),
          ray,
        );
      }
    }

    // Foam on the surface.
    final foam = Path()..moveTo(0, _waveY(0));
    for (var x = 0.0; x <= w; x += 8) {
      foam.lineTo(x, _waveY(x));
    }
    canvas.drawPath(
      foam,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.55 - 0.35 * night),
    );

    // Small background bubbles rising under the water.
    final small = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.22);
    final depth = h - s;
    for (var i = 0; i < _stars.length; i++) {
      final o = _stars[i];
      final drift = (engine.elapsed * (8 + i % 5)) % depth;
      final y = s + (o.dy * depth - drift) % depth;
      if (y < s + 6) continue;
      canvas.drawCircle(Offset(o.dx * w, y), 2.0 + (i % 4) * 1.5, small);
    }

    _drawBoat(canvas, night);
    _drawDiver(canvas, engine.elapsed);
    _drawDiver(canvas, engine.elapsed + 6.5);
  }

  /// Where the boat is: its middle and its deck height.
  Offset get _boat {
    final x = size.x * 0.7;
    return Offset(x, _waveY(x) - 3 + sin(engine.elapsed * 1.6) * 1.5);
  }

  void _drawBoat(Canvas canvas, double night) {
    final b = _boat;
    final bw = min(92.0, size.x * 0.24);
    canvas.save();
    canvas.translate(b.dx, b.dy);
    canvas.rotate(sin(engine.elapsed * 1.3) * 0.03);

    // Hull, with a stripe, sitting in the water.
    final hull = Path()
      ..moveTo(-bw / 2, -10)
      ..lineTo(bw / 2, -10)
      ..lineTo(bw / 2 - 10, 6)
      ..lineTo(-bw / 2 + 8, 6)
      ..close();
    canvas.drawPath(hull, Paint()..color = const Color(0xFFF5F3EC));
    canvas.drawRect(Rect.fromLTWH(-bw / 2 + 3, -4, bw - 8, 3), Paint()..color = const Color(0xFFE5484D));

    // Cabin; its windows light up at dusk.
    final cabin = Rect.fromLTWH(-bw * 0.05, -24, bw * 0.34, 14);
    canvas.drawRRect(RRect.fromRectAndRadius(cabin, const Radius.circular(3)),
        Paint()..color = const Color(0xFFE9E6DA));
    final lit = ((engine.progress - 0.6) / 0.15).clamp(0.0, 1.0);
    final window = Color.lerp(const Color(0xFF7FC8E8), const Color(0xFFFFD36B), lit)!;
    for (var i = 0; i < 2; i++) {
      canvas.drawRect(Rect.fromLTWH(cabin.left + 4 + i * (cabin.width / 2), -21, cabin.width / 2 - 8, 6),
          Paint()..color = window);
    }
    if (lit > 0) {
      canvas.drawCircle(Offset(cabin.center.dx, -18), 18,
          Paint()
            ..color = const Color(0xFFFFD36B).withValues(alpha: 0.25 * lit)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
    }

    // Mast and diving flag.
    final mast = Paint()
      ..color = const Color(0xFF5B5F6B)
      ..strokeWidth = 2;
    canvas.drawLine(Offset(-bw * 0.28, -10), Offset(-bw * 0.28, -36), mast);
    canvas.drawRect(Rect.fromLTWH(-bw * 0.28, -36, 14, 9), Paint()..color = const Color(0xFFE5484D));
    canvas.drawLine(Offset(-bw * 0.28, -27), Offset(-bw * 0.28 + 14, -36),
        Paint()
          ..color = const Color(0xFFFFFFFF)
          ..strokeWidth = 2);
    canvas.restore();
  }

  /// One diver's loop: jump off the boat, splash in, swim down breathing out
  /// little bubbles, and fade into the deep. Repeats every 13 seconds.
  void _drawDiver(Canvas canvas, double clock) {
    const cycle = 13.0, jump = 0.9;
    final c = clock % cycle;
    final b = _boat;
    final start = Offset(b.dx - 22, b.dy - 12);
    final entryX = b.dx - 58;
    final entry = Offset(entryX, _waveY(entryX));

    Offset pos;
    double angle;
    var alpha = 1.0;
    if (c < jump) {
      final u = c / jump;
      pos = Offset.lerp(start, entry, u)! - Offset(0, sin(pi * u) * 26);
      angle = -pi * 0.95 * u;
    } else {
      final u = c - jump;
      final d = u * 16;
      pos = Offset(entryX - u * 7 + sin(u * 0.9) * 6, entry.dy + 10 + d);
      angle = -pi * 0.82 + sin(u * 0.9) * 0.12;
      alpha = (1 - (u - 7) / 4).clamp(0.0, 1.0);
      if (pos.dy > size.y) alpha = 0;

      // Splash where the diver went in.
      if (u < 0.6) {
        final t = u / 0.6;
        canvas.drawOval(
          Rect.fromCenter(center: entry, width: 16 + 30 * t, height: 5 + 6 * t),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2 * (1 - t)
            ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.8 * (1 - t)),
        );
      }

      // Breath bubbles rising from the diver.
      final bubble = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.5 * alpha);
      for (var k = 0; k < 4; k++) {
        final rise = (u * 30 + k * 14) % 56;
        final y = pos.dy - 10 - rise;
        if (y > _surface + 4) {
          canvas.drawCircle(Offset(pos.dx - 6 + sin(rise * 0.2 + k) * 3, y), 1.5 + k * 0.4, bubble);
        }
      }
    }
    if (alpha <= 0) return;

    final kick = sin(clock * 7) * 0.35;
    final suit = Paint()
      ..color = const Color(0xFF1B2433).withValues(alpha: alpha)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final limb = Paint()
      ..color = const Color(0xFF1B2433).withValues(alpha: alpha)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final fin = Paint()
      ..color = const Color(0xFFFFC53D).withValues(alpha: alpha)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(angle);
    // Upright, the head is at the top: body, tank, arms, legs and fins.
    canvas.drawLine(const Offset(0, -6), const Offset(0, 6), suit);
    canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-5.5, -5, 3, 9), const Radius.circular(1.5)),
        Paint()..color = const Color(0xFFFFC53D).withValues(alpha: alpha));
    canvas.drawLine(const Offset(0, -5), const Offset(-3, -13), limb);
    canvas.drawLine(const Offset(0, -5), const Offset(3, -13), limb);
    canvas.drawCircle(const Offset(0, -10), 3.6, Paint()..color = const Color(0xFF1B2433).withValues(alpha: alpha));
    final legA = Offset(-3 + kick * 4, 14), legB = Offset(3 - kick * 4, 14);
    canvas.drawLine(const Offset(0, 6), legA, limb);
    canvas.drawLine(const Offset(0, 6), legB, limb);
    canvas.drawLine(legA, legA + const Offset(-1, 5), fin);
    canvas.drawLine(legB, legB + const Offset(1, 5), fin);
    canvas.restore();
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

    // The rim becomes the 10-second ring while the set is held, red at the end.
    final warn = s.holder != null &&
        engine.rules.holdSeconds - s.heldFor <= engine.rules.warnSeconds;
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
          ..color = (warn ? Palette.red : color).withValues(alpha: warn ? 1 : alpha),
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
      final labelColor = warn ? Palette.red : color;
      final tp = _painter(label, 12, s.reservedFor == Side.you ? Palette.background : labelColor,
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
            ..color = labelColor,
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
    final tp = _painter(f.text, 14, color.withValues(alpha: 1 - t), weight: FontWeight.w800);
    final y = f.y - 30 * t;
    tp.paint(canvas, Offset(f.x - tp.width / 2, y - tp.height / 2));
  }

  /// A bubble bursting into droplets, with the word found in it shown where
  /// it was, then fading as it floats up.
  void _drawPop(Canvas canvas, Pop p) {
    final t = (p.age / Pop.life).clamp(0.0, 1.0);
    final color = p.side == Side.you ? Palette.lime : Palette.magenta;
    final center = Offset(p.x, p.y);

    // The burst: the rim flies outward and thins, with droplets around it.
    final burst = (t / 0.35).clamp(0.0, 1.0);
    if (burst < 1) {
      final fade = 1 - burst;
      canvas.drawCircle(
        center,
        p.radius * (1 + 0.5 * burst),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4 * fade
          ..color = color.withValues(alpha: 0.8 * fade),
      );
      final drop = Paint()..color = color.withValues(alpha: 0.9 * fade);
      for (var i = 0; i < 12; i++) {
        final a = i * pi / 6 + p.x * 0.01;
        final dist = p.radius * (0.9 + 0.9 * burst);
        canvas.drawCircle(center + Offset(cos(a), sin(a)) * dist, 4 * fade + 1, drop);
      }
    }

    // The word: pops in, holds, then fades while rising a little.
    final grow = (t / 0.15).clamp(0.0, 1.0);
    final scale = 0.6 + 0.4 * Curves.easeOutBack.transform(grow);
    final alpha = t < 0.7 ? 1.0 : 1 - (t - 0.7) / 0.3;
    final rise = 24 * t;
    final word = _painter(p.word, 30, color.withValues(alpha: alpha), weight: FontWeight.w900);
    final points = _painter('+${p.total}', 16, Palette.text.withValues(alpha: alpha),
        weight: FontWeight.w700);
    canvas.save();
    canvas.translate(p.x, p.y - rise);
    canvas.scale(scale);
    word.paint(canvas, Offset(-word.width / 2, -word.height / 2 - 8));
    points.paint(canvas, Offset(-points.width / 2, word.height / 2));
    canvas.restore();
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
