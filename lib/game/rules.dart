/// Tunable numbers for a Scrap Bubble round.
///
/// Everything here comes from the Word game MVP plan and is meant to be
/// changed during playtests without touching the game code.
class Rules {
  const Rules({
    this.roundSeconds = 90,
    this.holdSeconds = 5,
    this.fastSeconds = 2,
    this.fastFactor = 1.5,
    this.priorityWindowSeconds = 1.5,
    this.maxCombo = 5,
    this.handSize = 7,
    this.minSetLetters = 2,
    this.minWordLength = 2,
    this.setsAtStart = 2,
    this.setsAtEnd = 4,
    this.crossSecondsAtStart = 9,
    this.crossSecondsAtEnd = 5.5,
    this.spawnGapSeconds = 0.7,
    this.shuffleEverySeconds = 1.6,
  });

  /// Length of a Classic round.
  final double roundSeconds;

  /// Time the catcher has to make a word before the set is released.
  final double holdSeconds;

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

  /// Seconds a set takes to cross the screen, at the start and at the end.
  final double crossSecondsAtStart;
  final double crossSecondsAtEnd;

  /// Pause between a set leaving and a new one coming in.
  final double spawnGapSeconds;

  /// Free sets reshuffle their letters this often.
  final double shuffleEverySeconds;
}
