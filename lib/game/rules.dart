/// Tunable numbers for a Scrap Bubble round.
///
/// Everything here comes from the Word game MVP plan and is meant to be
/// changed during playtests without touching the game code.
class Rules {
  const Rules({
    this.roundSeconds = 90,
    this.holdSeconds = 10,
    this.warnSeconds = 3,
    this.fastSeconds = 2,
    this.fastFactor = 1.5,
    this.priorityWindowSeconds = 1.5,
    this.maxCombo = 5,
    this.handSize = 7,
    this.minSetLetters = 2,
    this.minWordLength = 2,
    this.setsAtStart = 2,
    this.setsAtEnd = 4,
    this.riseSeconds = 10,
    this.bubbleGap = 8,
    this.spawnGapSeconds = 0.7,
  });

  /// Length of a Classic round.
  final double roundSeconds;

  /// Time the catcher has to make a word before the set is released.
  final double holdSeconds;

  /// The hold countdown turns red when this many seconds are left.
  final double warnSeconds;

  /// Words made faster than this get the speed bonus.
  final double fastSeconds;

  /// Speed bonus factor, applied to the tile total and rounded up, before combo.
  final double fastFactor;

  /// How long the next set stays reserved for the last scorer.
  final double priorityWindowSeconds;

  /// Highest combo multiplier.
  final int maxCombo;

  /// Tiles in each player's hand.
  final int handSize;

  /// A word must use at least this many letters from the caught set.
  final int minSetLetters;

  /// Shortest word that counts.
  final int minWordLength;

  /// Sets on screen at the start and near the end of a round.
  final int setsAtStart;
  final int setsAtEnd;

  /// Seconds a free set takes to rise from the bottom of the screen to the
  /// top and disappear, like a bubble going to the surface.
  final double riseSeconds;

  /// Smallest space, in pixels, kept between two bubbles so they never overlap.
  final double bubbleGap;

  /// Pause between a set leaving and a new one coming in.
  final double spawnGapSeconds;
}
