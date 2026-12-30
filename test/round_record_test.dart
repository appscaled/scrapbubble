import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:scrap_bubble/game/dictionary.dart';
import 'package:scrap_bubble/game/rival_brain.dart';
import 'package:scrap_bubble/game/round_engine.dart';
import 'package:scrap_bubble/online/round_record.dart';

void main() {
  test('a finished round is stored with the scores from the results screen', () {
    final dict = WordDictionary.fromText(File('assets/words/enable1.txt').readAsStringSync());
    final e = RoundEngine(dictionary: dict, rivalLevel: RivalLevel.hard, random: Random(1));
    e.setArea(390, 520);
    e.you
      ..score = 24
      ..bestCombo = 3
      ..words.add(ScoredWord('TRAIN', 5, true, 3, 24));
    e.rival.score = 12;

    expect(RoundRecord.fromEngine(e, RivalLevel.hard).toMap(), {
      'mode': 'classic',
      'level': 'hard',
      'score': 24,
      'boltScore': 12,
      'bestCombo': 3,
      'words': 1,
      'fastWords': 1,
    });
  });
}
