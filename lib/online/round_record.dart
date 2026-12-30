import 'dart:math';

import '../game/rival_brain.dart';
import '../game/round_engine.dart';

/// What is kept online about one finished round.
///
/// The field names and limits here must match `firestore.rules`.
class RoundRecord {
  const RoundRecord({
    required this.level,
    required this.score,
    required this.boltScore,
    required this.bestCombo,
    required this.words,
    required this.fastWords,
  });

  factory RoundRecord.fromEngine(RoundEngine engine, RivalLevel level) => RoundRecord(
        level: level,
        score: engine.you.score,
        boltScore: engine.rival.score,
        bestCombo: min(engine.you.bestCombo, engine.rules.maxCombo),
        words: engine.you.words.length,
        fastWords: engine.you.fastWords,
      );

  final RivalLevel level;
  final int score;
  final int boltScore;
  final int bestCombo;
  final int words;
  final int fastWords;

  /// The fields to store. The time is added by the server when it is saved.
  Map<String, Object> toMap() => {
        'mode': 'classic',
        'level': level.name,
        'score': score,
        'boltScore': boltScore,
        'bestCombo': bestCombo,
        'words': words,
        'fastWords': fastWords,
      };
}
