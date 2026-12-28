import 'dart:math';

import 'package:flutter/foundation.dart';

import 'dictionary.dart';
import 'letters.dart';
import 'rival_brain.dart';
import 'rules.dart';

enum Side { you, rival }

enum RoundPhase { playing, over }

/// One bubble: a set of letters rising through the play area.
class LetterSet {
  LetterSet({
    required this.id,
    required this.tiles,
    required this.x,
    required this.y,
    required this.vy,
    required this.wobbleAmp,
    required this.wobbleFreq,
    required this.phase,
  }) : baseX = x;

  final int id;
  final List<Tile> tiles;
  double x;
  double y;

  /// The line the bubble sways around. Pushes from other bubbles move it.
  double baseX;

  /// Vertical speed in pixels per second; negative is upward.
  double vy;
  final double wobbleAmp;
  final double wobbleFreq;
  final double phase;
  double age = 0;

  /// Who holds the set now, if anyone.
  Side? holder;

  /// Seconds since it was caught.
  double heldFor = 0;

  /// Whether the holder caught it during their priority window.
  bool caughtWithPriority = false;

  /// Who alone may catch it for now, and for how long.
  Side? reservedFor;
  double reserveLeft = 0;

  bool gone = false;

  double get radius => 34.0 + tiles.length * 9.0;

  bool isCatchableBy(Side side) =>
      !gone && holder == null && (reservedFor == null || reservedFor == side);
}

/// A word that scored, for the results screen.
class ScoredWord {
  ScoredWord(this.word, this.base, this.fast, this.combo, this.total);

  final String word;
  final int base;
  final bool fast;
  final int combo;
  final int total;
}

class PlayerState {
  PlayerState(this.side, this.name);

  final Side side;
  final String name;
  final List<Tile> hand = [];
  int score = 0;

  /// Words scored in a row while holding priority.
  int streak = 0;
  int bestCombo = 0;
  final List<ScoredWord> words = [];
  LetterSet? held;

  int get combo => streak;
  int get fastWords => words.where((w) => w.fast).length;
}

/// A short floating text in the play area, such as "Released".
class FloatText {
  FloatText(this.text, this.x, this.y, this.side);

  final String text;
  final double x;
  final double y;
  final Side? side;
  double age = 0;

  static const double life = 1.2;
}

/// A bubble popping after someone found a word in it: the bubble bursts and
/// the word shows where it was.
class Pop {
  Pop(this.word, this.total, this.x, this.y, this.radius, this.side);

  final String word;
  final int total;
  final double x;
  final double y;
  final double radius;
  final Side side;
  double age = 0;

  static const double life = 1.8;
}

enum SubmitResult { scored, tooShort, notAWord, tooFewSetLetters, noSet }

/// The whole state of one round, independent of how it is drawn.
///
/// The Flame game calls [tick] every frame and [tapAt] on taps; the Flutter
/// widgets read the state and call the composer methods.
class RoundEngine extends ChangeNotifier {
  RoundEngine({
    required this.dictionary,
    this.rules = const Rules(),
    RivalLevel rivalLevel = RivalLevel.medium,
    Random? random,
  })  : random = random ?? Random(),
        you = PlayerState(Side.you, 'You'),
        rival = PlayerState(Side.rival, 'Bolt') {
    tiles = TileFactory(this.random);
    brain = RivalBrain(rivalLevel, this.random);
    tiles.refill(you.hand, rules.handSize);
    tiles.refill(rival.hand, rules.handSize);
  }

  final WordDictionary dictionary;
  final Rules rules;
  final Random random;
  late final TileFactory tiles;
  late final RivalBrain brain;
  final PlayerState you;
  final PlayerState rival;

  final List<LetterSet> sets = [];
  final List<FloatText> floats = [];
  final List<Pop> pops = [];

  double width = 390;
  double height = 520;
  double elapsed = 0;
  bool paused = false;

  /// Turns the computer rival off, for tests and solo practice.
  bool rivalActive = true;
  RoundPhase phase = RoundPhase.playing;

  /// The tiles you have picked for your word, in order.
  final List<Tile> draft = [];

  /// Feedback for the composer, shown for a moment.
  String? message;
  double messageAge = 0;

  /// Latest line about the rival, for the top bar.
  String? rivalNews;

  /// Who gets the next set to themselves.
  Side? _pendingPriority;
  double _spawnIn = 0.2;
  int _nextSetId = 1;

  double get timeLeft => max(0, rules.roundSeconds - elapsed);
  double get progress => (elapsed / rules.roundSeconds).clamp(0.0, 1.0);

  PlayerState player(Side side) => side == Side.you ? you : rival;

  int get setCap {
    final span = rules.setsAtEnd - rules.setsAtStart;
    return min(rules.setsAtEnd, rules.setsAtStart + (progress * (span + 1)).floor());
  }

  void setArea(double w, double h) {
    width = w;
    height = h;
  }

  // ---------------------------------------------------------------- loop

  void tick(double dt) {
    if (paused || phase == RoundPhase.over) return;
    dt = min(dt, 0.1);
    elapsed += dt;

    _moveSets(dt);
    _updateHolds(dt);
    _updateReservations(dt);
    _spawn(dt);
    _updateRival(dt);

    for (final f in floats) {
      f.age += dt;
    }
    floats.removeWhere((f) => f.age > FloatText.life);
    for (final p in pops) {
      p.age += dt;
    }
    pops.removeWhere((p) => p.age > Pop.life);
    if (message != null) {
      messageAge += dt;
      if (messageAge > 1.6) message = null;
    }

    if (elapsed >= rules.roundSeconds) _endRound();
    notifyListeners();
  }

  void _moveSets(double dt) {
    // Free bubbles rise and sway gently; a held bubble stays where it was caught.
    for (final s in sets) {
      s.age += dt;
      if (s.holder == null) {
        s.y += s.vy * dt;
        s.x = s.baseX + sin(s.age * s.wobbleFreq + s.phase) * s.wobbleAmp;
      }
    }
    _keepApart();
    for (final s in sets) {
      if (s.holder == null && s.y + s.radius < -10) s.gone = true;
    }
    sets.removeWhere((s) {
      if (!s.gone) return false;
      if (s.reservedFor != null) _priorityLost(s.reservedFor!);
      return true;
    });
  }

  /// Pushes bubbles apart so they never overlap. A held bubble doesn't move;
  /// a free one slides around it.
  void _keepApart() {
    for (var pass = 0; pass < 4; pass++) {
      var moved = false;
      for (var i = 0; i < sets.length; i++) {
        for (var j = i + 1; j < sets.length; j++) {
          final a = sets[i], b = sets[j];
          final aFixed = a.holder != null, bFixed = b.holder != null;
          if (aFixed && bFixed) continue;
          var dx = b.x - a.x, dy = b.y - a.y;
          final need = a.radius + b.radius + rules.bubbleGap;
          final d2 = dx * dx + dy * dy;
          if (d2 >= need * need) continue;
          var d = sqrt(d2);
          if (d < 0.01) {
            dx = 1;
            dy = 0;
            d = 1;
          }
          var nx = dx / d, ny = dy / d;
          // Straight above or below: lean sideways so the lower one slides past.
          if (nx.abs() < 0.3) {
            final side = a.x != b.x ? (b.x > a.x ? 1.0 : -1.0) : (b.x <= width / 2 ? 1.0 : -1.0);
            nx = 0.3 * side;
            final len = sqrt(nx * nx + ny * ny);
            nx /= len;
            ny /= len;
          }
          final overlap = need - d;
          final shareA = aFixed ? 0.0 : (bFixed ? 1.0 : 0.5);
          final shareB = 1 - shareA;
          _shift(a, -nx * overlap * shareA, -ny * overlap * shareA);
          _shift(b, nx * overlap * shareB, ny * overlap * shareB);
          moved = true;
        }
      }
      if (!moved) break;
    }
  }

  void _shift(LetterSet s, double dx, double dy) {
    if (dx == 0 && dy == 0) return;
    final r = s.radius;
    final nx = s.x + dx;
    final clamped = nx.clamp(r, max(r, width - r)).toDouble();
    s.baseX += clamped - s.x;
    s.x = clamped;
    s.y += dy;
  }

  void _updateHolds(double dt) {
    for (final p in [you, rival]) {
      final s = p.held;
      if (s == null) continue;
      s.heldFor += dt;
      if (s.heldFor >= rules.holdSeconds) _release(p);
    }
  }

  void _updateReservations(double dt) {
    for (final s in sets) {
      if (s.reservedFor == null || s.holder != null) continue;
      s.reserveLeft -= dt;
      if (s.reserveLeft <= 0) {
        _priorityLost(s.reservedFor!);
        s.reservedFor = null;
      }
    }
  }

  void _priorityLost(Side side) {
    player(side).streak = 0;
  }

  void _spawn(double dt) {
    _spawnIn -= dt;
    final active = sets.length;
    if (active >= setCap) return;
    if (_pendingPriority == null && _spawnIn > 0) return;
    final s = _makeSet(_pendingPriority);
    // Wait until there is room at the bottom, so bubbles never overlap.
    if (s == null) return;
    sets.add(s);
    _pendingPriority = null;
    _spawnIn = rules.spawnGapSeconds;
  }

  /// A new set entering from the bottom, or null if there is no room yet.
  LetterSet? _makeSet(Side? reservedFor) {
    // Seed each set with a real word so it can always be solved, sometimes
    // with one extra letter mixed in.
    final seed = dictionary.randomWord(random.nextInt, 3, 5);
    final letters = seed.split('');
    if (letters.length < 6 && random.nextDouble() < 0.4) {
      letters.add(tiles.randomLetter());
    }
    letters.shuffle(random);

    final r = 34.0 + letters.length * 9.0;
    // Every set rises from just below the bottom edge to just above the top
    // in riseSeconds. A reserved set starts on screen so its owner can reach
    // it in time.
    final y = reservedFor != null ? height - r - 8 : height + r;
    final x = _freeSpot(r, y);
    if (x == null) return null;

    final s = LetterSet(
      id: _nextSetId++,
      tiles: [for (final l in letters) tiles.make(l)],
      x: x,
      y: y,
      vy: -(height + 2 * r) / rules.riseSeconds,
      wobbleAmp: 10,
      wobbleFreq: 1.2 + random.nextDouble() * 0.8,
      phase: random.nextDouble() * pi * 2,
    );
    s.x = x + sin(s.phase) * s.wobbleAmp;
    if (reservedFor != null) {
      s.reservedFor = reservedFor;
      s.reserveLeft = rules.priorityWindowSeconds;
    }
    return s;
  }

  /// A spot across the screen where a bubble of radius [r] at height [y]
  /// would not touch any other bubble, or null if there is none.
  double? _freeSpot(double r, double y) {
    final lo = r + 10, hi = max(lo, width - r - 10);
    // Room left after the gap and both bubbles' sway (10 px each).
    double roomAt(double x) {
      var room = double.infinity;
      for (final o in sets) {
        final dx = o.x - x, dy = o.y - y;
        room = min(room, sqrt(dx * dx + dy * dy) - o.radius - r - rules.bubbleGap - 20);
      }
      return room;
    }

    double? best;
    var bestRoom = 0.0;
    for (var i = 0; i < 12; i++) {
      final x = lo + random.nextDouble() * (hi - lo);
      final room = roomAt(x);
      if (room < 0) continue;
      // With nothing nearby any spot will do; keep the first, which is random.
      if (best == null || (room > bestRoom && room.isFinite)) {
        best = x;
        bestRoom = room;
      }
    }
    return best;
  }

  // ---------------------------------------------------------------- catching

  /// Handles a tap in the play area. Returns true if it caught a set.
  bool tapAt(double x, double y) {
    if (paused || phase == RoundPhase.over) return false;
    LetterSet? hit;
    for (final s in sets.reversed) {
      final dx = s.x - x, dy = s.y - y;
      if (dx * dx + dy * dy <= s.radius * s.radius) {
        hit = s;
        break;
      }
    }
    if (hit == null) return false;
    if (you.held != null) {
      _say('Finish your word first');
      return false;
    }
    if (hit.holder == Side.rival) {
      _say('Bolt has that one');
      return false;
    }
    if (!hit.isCatchableBy(Side.you)) {
      _say("Bolt's priority");
      return false;
    }
    catchSet(Side.you, hit);
    return true;
  }

  void catchSet(Side side, LetterSet s) {
    final p = player(side);
    assert(s.isCatchableBy(side) && p.held == null);
    s.holder = side;
    s.heldFor = 0;
    s.caughtWithPriority = s.reservedFor == side;
    s.reservedFor = null;
    p.held = s;
    if (!s.caughtWithPriority) p.streak = 0;
    if (side == Side.you) {
      draft.clear();
      message = null;
    } else {
      brain.onCaught(this, s);
    }
    notifyListeners();
  }

  void _release(PlayerState p) {
    final s = p.held!;
    s.holder = null;
    s.heldFor = 0;
    s.caughtWithPriority = false;
    p.held = null;
    p.streak = 0;
    floats.add(FloatText('Released', s.x, s.y - s.radius, p.side));
    if (p.side == Side.you) {
      draft.clear();
      _say('Time is up. The bubble floats free.');
    } else {
      rivalNews = 'Bolt let a bubble go';
      brain.onDone();
    }
  }

  // ---------------------------------------------------------------- composing

  bool isInDraft(Tile t) => draft.any((d) => d.id == t.id);

  void toggleTile(Tile t) {
    if (you.held == null) return;
    final i = draft.indexWhere((d) => d.id == t.id);
    if (i >= 0) {
      draft.removeAt(i);
    } else {
      draft.add(t);
    }
    notifyListeners();
  }

  /// Takes back the last tile picked for the word, like a backspace.
  void removeLastTile() {
    if (draft.isEmpty) return;
    draft.removeLast();
    notifyListeners();
  }

  void clearDraft() {
    draft.clear();
    notifyListeners();
  }

  String get draftWord => draft.map((t) => t.letter).join();

  SubmitResult submitDraft() {
    final result = submitWord(Side.you, draft);
    switch (result) {
      case SubmitResult.scored:
        draft.clear();
      case SubmitResult.tooShort:
        _say('Use at least ${rules.minWordLength} letters');
      case SubmitResult.notAWord:
        _say('$draftWord is not in the word list');
      case SubmitResult.tooFewSetLetters:
        _say('Use at least ${rules.minSetLetters} letters from the bubble');
      case SubmitResult.noSet:
        break;
    }
    notifyListeners();
    return result;
  }

  /// Checks and scores a word made of [wordTiles] for [side].
  SubmitResult submitWord(Side side, List<Tile> wordTiles) {
    final p = player(side);
    final s = p.held;
    if (s == null || phase == RoundPhase.over) return SubmitResult.noSet;
    if (wordTiles.length < rules.minWordLength) return SubmitResult.tooShort;
    final setIds = s.tiles.map((t) => t.id).toSet();
    final handIds = p.hand.map((t) => t.id).toSet();
    final ids = <int>{};
    for (final t in wordTiles) {
      if (!ids.add(t.id) || (!setIds.contains(t.id) && !handIds.contains(t.id))) {
        return SubmitResult.notAWord;
      }
    }
    final fromSet = wordTiles.where((t) => setIds.contains(t.id)).length;
    if (fromSet < rules.minSetLetters) return SubmitResult.tooFewSetLetters;
    final word = wordTiles.map((t) => t.letter).join();
    if (!dictionary.contains(word)) return SubmitResult.notAWord;

    final base = wordTiles.fold(0, (sum, t) => sum + t.points);
    final fast = s.heldFor < rules.fastSeconds;
    p.streak = s.caughtWithPriority && p.streak > 0 ? p.streak + 1 : 1;
    final combo = min(p.streak, rules.maxCombo);
    final total = scoreWord(base, fast: fast, combo: combo, rules: rules);
    p.score += total;
    p.bestCombo = max(p.bestCombo, combo);
    p.words.add(ScoredWord(word, base, fast, combo, total));

    pops.add(Pop(word, total, s.x, s.y, s.radius, side));
    if (side == Side.rival) rivalNews = 'Bolt scored $word +$total';

    // The set pops; used hand tiles are replaced from the bag.
    s.gone = true;
    s.holder = null;
    sets.remove(s);
    p.held = null;
    p.hand.removeWhere((t) => ids.contains(t.id));
    tiles.refill(p.hand, rules.handSize);

    // The scorer gets the next set to themselves for a moment.
    for (final other in sets) {
      if (other.reservedFor != null && other.reservedFor != side) {
        _priorityLost(other.reservedFor!);
        other.reservedFor = null;
      }
    }
    _pendingPriority = side;
    if (side == Side.rival) brain.onDone();
    return SubmitResult.scored;
  }

  /// Tile total, times the speed bonus (rounded up), times the combo.
  static int scoreWord(int base, {required bool fast, required int combo, Rules rules = const Rules()}) {
    final withBonus = fast ? (base * rules.fastFactor).ceil() : base;
    return withBonus * combo;
  }

  // ---------------------------------------------------------------- rival

  void _updateRival(double dt) {
    if (rivalActive) brain.update(this, dt);
  }

  // ---------------------------------------------------------------- end

  void _endRound() {
    phase = RoundPhase.over;
    for (final p in [you, rival]) {
      p.held?.holder = null;
      p.held = null;
    }
    draft.clear();
  }

  Side? get winner {
    if (you.score == rival.score) return null;
    return you.score > rival.score ? Side.you : Side.rival;
  }

  void togglePause() {
    paused = !paused;
    notifyListeners();
  }

  void _say(String text) {
    message = text;
    messageAge = 0;
    notifyListeners();
  }
}
