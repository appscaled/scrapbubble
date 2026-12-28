import 'dart:math';

import 'dictionary.dart';
import 'round_engine.dart';

enum RivalLevel { easy, medium, hard }

/// How the computer rival Bolt plays. Difficulty is just timing and how
/// often Bolt finds a word.
class RivalBrain {
  RivalBrain(this.level, this.random);

  final RivalLevel level;
  final Random random;

  /// Seconds Bolt waits before catching a free set.
  (double, double) get _catchDelay => switch (level) {
        RivalLevel.easy => (2.6, 4.2),
        RivalLevel.medium => (1.9, 3.3),
        RivalLevel.hard => (1.1, 2.2),
      };

  /// Seconds Bolt takes to make a word.
  (double, double) get _solveTime => switch (level) {
        RivalLevel.easy => (3.0, 4.8),
        RivalLevel.medium => (2.4, 4.6),
        RivalLevel.hard => (1.6, 3.6),
      };

  /// Chance that Bolt finds a word at all.
  double get _findChance => switch (level) {
        RivalLevel.easy => 0.6,
        RivalLevel.medium => 0.75,
        RivalLevel.hard => 0.9,
      };

  /// Seconds Bolt needs to spot a set reserved for him. The window is
  /// 1.5 s, so a slow reaction loses the priority.
  (double, double) get _priorityDelay => switch (level) {
        RivalLevel.easy => (0.8, 2.2),
        RivalLevel.medium => (0.5, 1.8),
        RivalLevel.hard => (0.3, 1.2),
      };

  /// Longest word Bolt plays, so he sticks to words a person might find.
  int get _maxWordLength => switch (level) {
        RivalLevel.easy => 4,
        RivalLevel.medium => 5,
        RivalLevel.hard => 6,
      };

  int? _targetId;
  double _catchIn = 0;
  double _restFor = 1.5;
  WordPlan? _plan;
  double _submitAt = 0;

  double _between((double, double) range) =>
      range.$1 + random.nextDouble() * (range.$2 - range.$1);

  void update(RoundEngine e, double dt) {
    final me = e.rival;
    if (me.held != null) {
      final plan = _plan;
      if (plan != null && me.held!.heldFor >= _submitAt) {
        _plan = null;
        e.submitWord(Side.rival, plan.tiles);
      }
      return;
    }

    final hasPriority = e.sets.any((s) => s.reservedFor == Side.rival && s.holder == null);
    if (_restFor > 0 && !hasPriority) {
      _restFor -= dt;
      return;
    }

    // Pick a set to go for: its own priority set first, else a free one
    // that is well inside the screen.
    final catchable = e.sets
        .where((s) =>
            s.isCatchableBy(Side.rival) &&
            s.y > s.radius * 0.5 &&
            s.y < e.height - s.radius * 0.5)
        .toList();
    if (catchable.isEmpty) {
      _targetId = null;
      return;
    }
    final target = catchable.where((s) => s.reservedFor == Side.rival).firstOrNull ??
        catchable.where((s) => s.id == _targetId).firstOrNull;
    if (target == null) {
      final pick = catchable[random.nextInt(catchable.length)];
      _targetId = pick.id;
      _catchIn = pick.reservedFor == Side.rival
          ? _between(_priorityDelay)
          : _between(_catchDelay);
      return;
    }
    if (_targetId != target.id) {
      _targetId = target.id;
      _catchIn = target.reservedFor == Side.rival
          ? _between(_priorityDelay)
          : _between(_catchDelay);
    }
    _catchIn -= dt;
    if (_catchIn <= 0) {
      e.catchSet(Side.rival, target);
    }
  }

  void onCaught(RoundEngine e, LetterSet s) {
    _targetId = null;
    _plan = null;
    if (random.nextDouble() > _findChance) return;
    final plans = e.dictionary.findWords(
      s.tiles,
      e.rival.hand,
      minSetLetters: e.rules.minSetLetters,
      minLength: max(3, e.rules.minWordLength),
    );
    final fitting = plans.where((p) => p.word.length <= _maxWordLength).toList();
    if (fitting.isEmpty) return;
    // Any fitting word, not the best one, so Bolt plays like a person.
    _plan = fitting[random.nextInt(fitting.length)];
    _submitAt = min(_between(_solveTime), e.rules.holdSeconds - 0.2);
  }

  void onDone() {
    _plan = null;
    _restFor = 0.6 + random.nextDouble() * 1.2;
  }
}
