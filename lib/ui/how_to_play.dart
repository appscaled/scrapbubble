import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../game/letters.dart';
import '../game/rules.dart';
import 'palette.dart';

/// An animated, swipeable How to play: one short looping scene per rule.
///
/// Pops with `true` when the player taps Play now on the last step.
class HowToPlayScreen extends StatefulWidget {
  const HowToPlayScreen({super.key, this.rules = const Rules()});

  final Rules rules;

  @override
  State<HowToPlayScreen> createState() => _HowToPlayScreenState();
}

class _Step {
  const _Step(this.title, this.caption);

  final String title;
  final String caption;
}

class _HowToPlayScreenState extends State<HowToPlayScreen> with SingleTickerProviderStateMixin {
  final _pages = PageController();
  late final AnimationController _anim =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 3600));
  int _page = 0;

  List<_Step> get _steps {
    final r = widget.rules;
    String n(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();
    return [
      const _Step('Catch a bubble', 'Letter bubbles rise from the deep. Tap one to catch it.'),
      _Step('Beat the ring',
          'You have ${n(r.holdSeconds)} seconds to make a word. The ring shows the time left and turns red at the end.'),
      _Step('Spell a word',
          'Use at least ${r.minSetLetters} letters from the bubble, plus any tiles from your hand. Tap tiles in order, then Submit.'),
      _Step('Score points',
          'Tiles are worth 1, 2, 3 or 5. A word made in under ${n(r.fastSeconds)} seconds scores ${n(r.fastFactor)} times as much.'),
      _Step('Build a combo',
          'Score and the next bubble is yours alone for ${n(r.priorityWindowSeconds)} seconds. Catch it and score again to grow your combo, up to x${r.maxCombo}.'),
      _Step('Race Bolt',
          "No word in time and the bubble floats free for anyone. Beat Bolt's score in ${n(r.roundSeconds)} seconds."),
    ];
  }

  @override
  void initState() {
    super.initState();
    _anim.repeat();
  }

  @override
  void dispose() {
    _anim.dispose();
    _pages.dispose();
    super.dispose();
  }

  void _go(int page) {
    _pages.animateToPage(page, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final steps = _steps;
    final last = _page == steps.length - 1;
    final still = MediaQuery.of(context).disableAnimations;
    if (still && _anim.isAnimating) {
      _anim
        ..stop()
        ..value = 0.8;
    }
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Back to home',
                        onPressed: () => Navigator.of(context).pop(false),
                        icon: const Icon(Icons.close_rounded, color: Palette.textMuted),
                      ),
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var i = 0; i < steps.length; i++)
                              GestureDetector(
                                onTap: () => _go(i),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 12),
                                  width: i == _page ? 22 : 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: i == _page ? Palette.lime : Palette.line,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('Skip', style: TextStyle(color: Palette.textSoft)),
                      ),
                    ],
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _pages,
                      itemCount: steps.length,
                      onPageChanged: (p) {
                        setState(() => _page = p);
                        if (!still) {
                          _anim.value = 0;
                          _anim.repeat();
                        }
                      },
                      itemBuilder: (context, i) => Column(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(24),
                              child: CustomPaint(
                                painter: _StepPainter(i, _anim, widget.rules),
                                child: const SizedBox.expand(),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            '${i + 1}. ${steps[i].title}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 72,
                            child: Text(
                              steps[i].caption,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 16, height: 1.4, color: Palette.textSoft),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (_page > 0)
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(minimumSize: const Size(96, 52)),
                          onPressed: () => _go(_page - 1),
                          child: const Text('Back'),
                        ),
                      if (_page > 0) const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            backgroundColor: Palette.lime,
                            foregroundColor: Palette.background,
                            textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                          ),
                          onPressed: last ? () => Navigator.of(context).pop(true) : () => _go(_page + 1),
                          child: Text(last ? 'Play now' : 'Next'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Draws one step's looping scene. [t] runs from 0 to 1 and repeats.
class _StepPainter extends CustomPainter {
  _StepPainter(this.step, this.anim, this.rules) : super(repaint: anim);

  final int step;
  final Animation<double> anim;
  final Rules rules;

  static const _bubbleLetters = ['T', 'R', 'O'];
  static const _hand = ['A', 'I', 'N', 'S', 'E', 'L', 'D'];

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value;
    _sea(canvas, size, t);
    switch (step) {
      case 0:
        _catch(canvas, size, t);
      case 1:
        _ring(canvas, size, t);
      case 2:
        _spell(canvas, size, t);
      case 3:
        _score(canvas, size, t);
      case 4:
        _combo(canvas, size, t);
      default:
        _race(canvas, size, t);
    }
  }

  @override
  bool shouldRepaint(_StepPainter old) => old.step != step;

  // ------------------------------------------------------------ scenes

  void _catch(Canvas c, Size s, double t) {
    final w = s.width, h = s.height;
    // Two small bubbles keep rising behind.
    for (final (x, phase, letters) in [
      (0.2, 0.1, ['C', 'U', 'P']),
      (0.8, 0.55, ['M', 'E', 'G']),
    ]) {
      final u = (t + phase) % 1;
      _bubble(c, Offset(w * x, h + 60 - u * (h + 120)), 46, Palette.cyan, letters, tile: 22);
    }
    // The main bubble rises, then gets tapped.
    final rise = _ease((t / 0.45).clamp(0.0, 1.0));
    final center = Offset(w * 0.5, h + 70 - rise * (h * 0.55 + 70));
    final caught = t > 0.55;
    _bubble(c, center, 62, caught ? Palette.lime : Palette.cyan, _bubbleLetters,
        ring: caught ? 1 : null);
    if (t > 0.38 && t < 0.8) {
      _finger(c, center + const Offset(18, 26), ((t - 0.5) / 0.1).clamp(0.0, 1.0));
    }
    if (caught) {
      _label(c, center - const Offset(0, 98), 'Caught!', Palette.lime, filled: true,
          alpha: ((t - 0.55) / 0.1).clamp(0.0, 1.0));
    }
  }

  void _ring(Canvas c, Size s, double t) {
    final center = Offset(s.width / 2, s.height * 0.46);
    final left = 1 - t;
    final secs = (rules.holdSeconds * left).ceil();
    final warn = rules.holdSeconds * left <= rules.warnSeconds;
    final color = warn ? Palette.red : Palette.lime;
    _bubble(c, center, 70, Palette.lime, _bubbleLetters, ring: left, ringColor: color);
    _text(c, '$secs', center + const Offset(0, 116), 40, color, FontWeight.w900);
    _text(c, 'seconds left', center + const Offset(0, 146), 14, Palette.textSoft, FontWeight.w500);
    if (warn) {
      // A gentle pulse in the last seconds.
      final pulse = (sin(t * pi * 18) + 1) / 2;
      c.drawCircle(
        center,
        90 + pulse * 8,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Palette.red.withValues(alpha: 0.3 + 0.3 * pulse),
      );
    }
  }

  void _spell(Canvas c, Size s, double t) {
    final w = s.width, h = s.height;
    const tile = 34.0, gap = 6.0;
    final r = min(60.0, h * 0.17);
    final bubbleC = Offset(w / 2, 34 + r);
    _bubble(c, bubbleC, r, Palette.lime, const [], ring: 0.7);
    _text(c, 'From the bubble', Offset(w / 2, 14), 13, Palette.lime, FontWeight.w700);

    // Where each tile sits in the bubble and in the hand.
    final bubbleSpots = [
      for (var i = 0; i < 3; i++) Offset(bubbleC.dx + (i - 1) * (tile + gap), bubbleC.dy),
    ];
    final handW = min((w - 24 - gap * 6) / 7, 40.0);
    final handTop = h - handW * 1.15 - 18;
    final handSpots = [
      for (var i = 0; i < 7; i++)
        Offset(w / 2 + (i - 3) * (handW + gap), handTop + handW * 0.575),
    ];
    _text(c, 'Your hand', Offset(w / 2, handTop - 14), 13, Palette.textMuted, FontWeight.w700);

    // TRAIN: T and R from the bubble, A, I and N from the hand.
    final word = [(true, 0), (true, 1), (false, 0), (false, 1), (false, 2)];
    final rowY = bubbleC.dy + r + 36;
    final rowSpots = [
      for (var i = 0; i < 5; i++) Offset(w / 2 + (i - 2) * (tile + gap), rowY),
    ];
    // Empty slots.
    for (final p in rowSpots) {
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: p, width: tile, height: tile * 1.1),
            const Radius.circular(9)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Palette.textMuted.withValues(alpha: 0.4),
      );
    }

    final moved = <(bool, int), double>{};
    for (var k = 0; k < word.length; k++) {
      final start = 0.08 + k * 0.12;
      moved[word[k]] = _ease(((t - start) / 0.12).clamp(0.0, 1.0));
    }
    for (var i = 0; i < 3; i++) {
      final m = moved[(true, i)] ?? 0;
      if (m < 1) _tile(c, bubbleSpots[i], tile, _bubbleLetters[i], Palette.lime, alpha: 1 - m * 0.7);
    }
    for (var i = 0; i < 7; i++) {
      final m = moved[(false, i)] ?? 0;
      _tile(c, handSpots[i], handW, _hand[i], Palette.handBorder, alpha: m > 0 ? 0.3 : 1);
    }
    for (var k = 0; k < word.length; k++) {
      final m = moved[word[k]]!;
      if (m <= 0) continue;
      final (fromBubble, i) = word[k];
      final from = fromBubble ? bubbleSpots[i] : handSpots[i];
      final letter = fromBubble ? _bubbleLetters[i] : _hand[i];
      final p = Offset.lerp(from, rowSpots[k], m)! - Offset(0, sin(m * pi) * 30);
      _tile(c, p, tile, letter, Palette.lime, filled: m >= 1);
    }
    if (t > 0.72) {
      final a = ((t - 0.72) / 0.08).clamp(0.0, 1.0);
      _label(c, Offset(w / 2, rowY + 46), 'Submit TRAIN', Palette.lime, filled: true, alpha: a);
    }
  }

  void _score(Canvas c, Size s, double t) {
    final w = s.width, h = s.height;
    final center = Offset(w / 2, h * 0.3);
    // The bubble pops.
    if (t < 0.18) {
      _bubble(c, center, 62, Palette.lime, const ['T', 'R', 'A', 'I', 'N'], tile: 24);
    } else {
      final u = ((t - 0.18) / 0.4).clamp(0.0, 1.0);
      c.drawCircle(
        center,
        60 + 80 * u,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4 * (1 - u)
          ..color = Palette.lime.withValues(alpha: 1 - u),
      );
      final drop = Paint()..color = Palette.cyan.withValues(alpha: 1 - u);
      for (var i = 0; i < 10; i++) {
        final a = i / 10 * pi * 2;
        c.drawCircle(center + Offset(cos(a), sin(a)) * (50 + 90 * u), 5 * (1 - u) + 1, drop);
      }
      _text(c, '+8', center - Offset(0, 40 * u), 34, Palette.lime.withValues(alpha: 1 - u * 0.6),
          FontWeight.w900);
    }
    // How the score is made.
    final lines = [
      (0.25, 'TRAIN = 5 points', Palette.text, 18.0),
      (0.42, 'made in 1.4 s, so x1.5', Palette.cyan, 16.0),
      (0.58, '7.5 rounds up to 8', Palette.lime, 22.0),
    ];
    var y = h * 0.56;
    for (final (start, text, color, size) in lines) {
      final a = ((t - start) / 0.08).clamp(0.0, 1.0);
      if (a > 0) _text(c, text, Offset(w / 2, y + (1 - a) * 10), size, color.withValues(alpha: a), FontWeight.w800);
      y += size + 14;
    }
    // Tile values.
    final values = ['A', 'C', 'K', 'Z'];
    const tile = 34.0;
    for (var i = 0; i < 4; i++) {
      _tile(c, Offset(w / 2 + (i - 1.5) * (tile + 12), h - 36), tile, values[i], Palette.handBorder);
    }
  }

  void _combo(Canvas c, Size s, double t) {
    final w = s.width, h = s.height;
    final center = Offset(w / 2, h * 0.36);
    final window = rules.priorityWindowSeconds;
    final caught = t > 0.4;
    final left = caught ? window * 0.4 : window * (1 - t / 0.4 * 0.6);
    _bubble(c, center, 60, Palette.lime, const ['G', 'A', 'M', 'E'], tile: 26, ring: caught ? 1 : null);
    if (!caught) {
      _label(c, center - const Offset(0, 92), 'Yours only · ${left.toStringAsFixed(1)} s', Palette.lime,
          filled: true);
    }
    if (t > 0.2 && t < 0.6) _finger(c, center + const Offset(18, 26), ((t - 0.32) / 0.08).clamp(0.0, 1.0));

    // Combo meter: five small bubbles fill up.
    final level = (1 + ((t - 0.4).clamp(0.0, 0.6) / 0.6 * (rules.maxCombo - 1)).floor()).clamp(1, rules.maxCombo);
    final y = h * 0.74;
    const r = 18.0;
    for (var i = 0; i < rules.maxCombo; i++) {
      final p = Offset(w / 2 + (i - (rules.maxCombo - 1) / 2) * (r * 2 + 10), y);
      final on = i < level;
      c.drawCircle(
        p,
        r,
        Paint()..color = (on ? Palette.magenta : Palette.panel).withValues(alpha: on ? 0.9 : 0.8),
      );
      c.drawCircle(
        p,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = on ? Palette.magenta : Palette.line,
      );
      _text(c, 'x${i + 1}', p, 13, on ? Palette.background : Palette.textMuted, FontWeight.w800);
    }
    _text(c, 'Combo x$level', Offset(w / 2, y + 44), 22, Palette.magenta, FontWeight.w900);
  }

  void _race(Canvas c, Size s, double t) {
    final w = s.width, h = s.height;
    // Your bubble runs out of time and floats free.
    final free = t > 0.35;
    final drift = free ? _ease(((t - 0.35) / 0.65).clamp(0.0, 1.0)) : 0.0;
    final mine = Offset(w * 0.3, h * 0.42 - drift * h * 0.5);
    _bubble(c, mine, 50, free ? Palette.cyan : Palette.lime, const ['Q', 'U', 'Z'], tile: 24,
        ring: free ? null : max(0.02, 0.2 - t / 0.35 * 0.2), ringColor: Palette.red);
    _label(c, mine - const Offset(0, 78), free ? 'Free again' : 'Time is up', free ? Palette.cyan : Palette.red);

    // Bolt holds another one.
    final bolt = Offset(w * 0.72, h * 0.36 + sin(t * pi * 2) * 6);
    _bubble(c, bolt, 50, Palette.magenta, const ['F', 'O', 'X'], tile: 24, alpha: 0.6, ring: 1 - t * 0.8);
    _label(c, bolt - const Offset(0, 78), 'Bolt has this', Palette.magenta);

    // The scoreboard.
    final y = h * 0.8;
    final you = 96 + (t * 40).floor();
    final b = 88 + (t * 30).floor();
    _text(c, 'You $you', Offset(w * 0.3, y), 24, Palette.lime, FontWeight.w900);
    _text(c, 'Bolt $b', Offset(w * 0.72, y), 24, Palette.magenta, FontWeight.w900);
  }

  // ------------------------------------------------------------ pieces

  void _sea(Canvas c, Size s, double t) {
    final rect = Offset.zero & s;
    c.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1C5F86), Color(0xFF0B2A50), Palette.background],
          stops: [0.0, 0.55, 1.0],
        ).createShader(rect),
    );
    // Light rays and tiny rising specks.
    final ray = Paint()..color = const Color(0x0FFFFFFF);
    for (var i = 0; i < 3; i++) {
      final x = s.width * (0.15 + i * 0.33);
      c.drawPath(
        Path()
          ..moveTo(x - 8, 0)
          ..lineTo(x + 16, 0)
          ..lineTo(x + 60, s.height * 0.8)
          ..lineTo(x + 8, s.height * 0.8)
          ..close(),
        ray,
      );
    }
    final speck = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Palette.cyan.withValues(alpha: 0.35);
    for (var i = 0; i < 14; i++) {
      final x = s.width * ((i * 0.137 + 0.05) % 1);
      final y = s.height - ((t + i * 0.071) % 1) * (s.height + 20);
      c.drawCircle(Offset(x + sin(t * pi * 2 + i) * 4, y), 2.0 + i % 3, speck);
    }
  }

  void _bubble(Canvas c, Offset center, double r, Color color, List<String> letters,
      {double tile = 28, double alpha = 1, double? ring, Color? ringColor}) {
    c.drawCircle(
      center,
      r + 4,
      Paint()
        ..color = color.withValues(alpha: 0.25 * alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    c.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.36, -0.44),
          colors: [
            Color.fromRGBO(255, 255, 255, 0.28 * alpha),
            color.withValues(alpha: 0.06 * alpha),
            color.withValues(alpha: 0.24 * alpha),
          ],
          stops: const [0.0, 0.1, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );
    c.drawCircle(
      center,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color.withValues(alpha: 0.9 * alpha),
    );
    c.drawArc(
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
    if (ring != null) {
      c.drawArc(
        Rect.fromCircle(center: center, radius: r + 8),
        -pi / 2,
        2 * pi * ring.clamp(0.0, 1.0),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..color = (ringColor ?? color).withValues(alpha: alpha),
      );
    }
    final n = letters.length;
    if (n == 0) return;
    final rows = n <= 3 ? [n] : [(n + 1) ~/ 2, n ~/ 2];
    final gap = tile * 0.15;
    var top = center.dy - (rows.length * tile * 1.1 + (rows.length - 1) * gap) / 2 + tile * 0.55;
    var k = 0;
    for (final count in rows) {
      for (var i = 0; i < count; i++) {
        final x = center.dx + (i - (count - 1) / 2) * (tile + gap);
        _tile(c, Offset(x, top), tile, letters[k++], color, alpha: alpha);
      }
      top += tile * 1.1 + gap;
    }
  }

  void _tile(Canvas c, Offset center, double size, String letter, Color color,
      {bool filled = false, double alpha = 1}) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: size, height: size * 1.1),
      Radius.circular(size * 0.24),
    );
    c.drawRRect(rect, Paint()..color = (filled ? color : Palette.panel).withValues(alpha: 0.95 * alpha));
    c.drawRRect(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = color.withValues(alpha: alpha),
    );
    final fg = (filled ? Palette.background : color).withValues(alpha: alpha);
    _text(c, letter, center - Offset(0, size * 0.1), size * 0.48, fg, FontWeight.w800);
    _text(c, '${pointsFor(letter)}', center + Offset(0, size * 0.32), size * 0.22, fg, FontWeight.w600);
  }

  void _label(Canvas c, Offset center, String text, Color color, {bool filled = false, double alpha = 1}) {
    final tp = _painter(text, 13, (filled ? Palette.background : color).withValues(alpha: alpha), FontWeight.w700);
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: tp.width + 22, height: 26),
      const Radius.circular(13),
    );
    if (filled) {
      c.drawRRect(rect, Paint()..color = color.withValues(alpha: alpha));
    } else {
      c.drawRRect(rect, Paint()..color = Palette.background.withValues(alpha: 0.5 * alpha));
      c.drawRRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = color.withValues(alpha: alpha),
      );
    }
    tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
  }

  /// A fingertip that presses down at [press] = 1, with a ripple.
  void _finger(Canvas c, Offset at, double press) {
    final lift = (1 - press) * 14;
    final tip = at + Offset(lift, lift);
    if (press > 0) {
      c.drawCircle(
        at,
        14 + press * 26,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = Palette.text.withValues(alpha: 0.7 * (1 - press * 0.6)),
      );
    }
    // A simple finger: a rounded stroke ending in a round tip.
    final finger = Paint()
      ..color = const Color(0xFFF6D7C3)
      ..strokeWidth = 22
      ..strokeCap = StrokeCap.round;
    c.drawLine(tip, tip + const Offset(26, 46), finger);
    c.drawCircle(tip + const Offset(2, 3), 5, Paint()..color = const Color(0x66FFFFFF));
  }

  void _text(Canvas c, String text, Offset center, double size, Color color, FontWeight weight) {
    final tp = _painter(text, size, color, weight);
    tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
  }

  TextPainter _painter(String text, double size, Color color, FontWeight weight) => TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(fontSize: size, color: color, fontWeight: weight, height: 1),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

  double _ease(double x) => 1 - pow(1 - x, 3).toDouble();
}
