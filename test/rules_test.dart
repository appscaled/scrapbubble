import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:scrap_bubble/game/dictionary.dart';
import 'package:scrap_bubble/game/letters.dart';
import 'package:scrap_bubble/game/round_engine.dart';

void main() {
  String wordFile(String name) => File('assets/words/$name').readAsStringSync();
  final dict = WordDictionary.fromText(
    wordFile('enable1.txt'),
    extra: wordFile('extra.txt'),
    blocked: wordFile('blocked.txt'),
  );

  RoundEngine newEngine({int seed = 1}) {
    final e = RoundEngine(dictionary: dict, random: Random(seed));
    e.setArea(390, 520);
    return e;
  }

  /// Puts a held set with [setLetters] in your hands and sets your hand.
  LetterSet holdSet(RoundEngine e, String setLetters, String hand, {Side side = Side.you}) {
    final p = e.player(side);
    p.hand
      ..clear()
      ..addAll(hand.split('').map(e.tiles.make));
    final s = LetterSet(
      id: 999,
      tiles: setLetters.split('').map(e.tiles.make).toList(),
      x: 200,
      y: 200,
      vy: 0,
      wobbleAmp: 0,
      wobbleFreq: 1,
      phase: 0,
    );
    e.sets.add(s);
    e.catchSet(side, s);
    return s;
  }

  List<Tile> pick(String word, List<Tile> from) {
    final left = [...from];
    return [
      for (final c in word.split(''))
        left.removeAt(left.indexWhere((t) => t.letter == c)),
    ];
  }

  test('the word list loads', () {
    expect(dict.length, greaterThan(160000));
    expect(dict.contains('TRAIN'), isTrue);
    expect(dict.contains('QXZT'), isFalse);
  });

  test('modern words are added and blocked words are left out', () {
    for (final w in ['QI', 'ZA', 'EMAIL', 'SELFIE']) {
      expect(dict.contains(w), isTrue, reason: w);
    }
    for (final line in wordFile('blocked.txt').split('\n')) {
      final w = line.trim();
      if (w.isEmpty || w.startsWith('#')) continue;
      expect(dict.contains(w), isFalse, reason: w);
    }
    // Innocent words that merely look like blocked ones.
    for (final w in ['ARSENAL', 'SQUAWK', 'GRAPE', 'SNIGGER', 'SHITAKE']) {
      expect(dict.contains(w), isTrue, reason: w);
    }
  });

  test('tile values follow the 1/2/3/5 scale', () {
    expect(pointsFor('A'), 1);
    expect(pointsFor('C'), 2);
    expect(pointsFor('K'), 3);
    expect(pointsFor('Z'), 5);
    expect('TRAIN'.split('').map(pointsFor).reduce((a, b) => a + b), 5);
  });

  test('scoring: speed bonus is rounded up and applied before combo', () {
    expect(RoundEngine.scoreWord(5, fast: false, combo: 1), 5);
    expect(RoundEngine.scoreWord(5, fast: false, combo: 3), 15);
    expect(RoundEngine.scoreWord(5, fast: true, combo: 3), 24); // TRAIN fast at x3
    expect(RoundEngine.scoreWord(7, fast: false, combo: 5), 35); // MOLDS at x5
  });

  test('a word needs at least 2 letters from the caught set', () {
    final e = newEngine();
    final s = holdSet(e, 'TRX', 'AINEOSL');
    final hand = e.you.hand;
    // TAIN uses only one set letter.
    var tiles = [s.tiles[0], ...pick('AIN', hand)];
    expect(e.submitWord(Side.you, tiles), SubmitResult.tooFewSetLetters);
    // TRAIN uses T and R from the set.
    tiles = [s.tiles[0], s.tiles[1], ...pick('AIN', hand)];
    expect(e.submitWord(Side.you, tiles), SubmitResult.scored);
    expect(e.you.score, 8); // 5 points, made at once: 5 x 1.5 rounded up
    expect(e.you.hand.length, 7); // refilled
    expect(e.sets.contains(s), isFalse);
  });

  test('words not in the list are refused and the set stays held', () {
    final e = newEngine();
    final s = holdSet(e, 'QZX', 'AEIOUST');
    expect(e.submitWord(Side.you, [s.tiles[0], s.tiles[1]]), SubmitResult.notAWord);
    expect(e.you.held, s);
  });

  test('a set is released after 10 seconds with no word', () {
    final e = newEngine()..rivalActive = false;
    final s = holdSet(e, 'CAT', 'EIOUNRS');
    for (var i = 0; i < 98; i++) {
      e.tick(0.1);
    }
    expect(e.you.held, s);
    for (var i = 0; i < 4; i++) {
      e.tick(0.1);
    }
    expect(e.you.held, isNull);
    expect(s.holder, isNull);
    expect(s.isCatchableBy(Side.rival), isTrue);
    expect(e.you.combo, 0);
  });

  test('no speed bonus after 2 seconds', () {
    final e = newEngine();
    e.rivalActive = false;
    final s = holdSet(e, 'TRAIN', 'EEEEEEE');
    s.heldFor = 2.5;
    expect(e.submitWord(Side.you, s.tiles.toList()), SubmitResult.scored);
    expect(e.you.score, 5);
    expect(e.you.words.single.fast, isFalse);
  });

  test('scoring gives priority on the next set, and catching it grows the combo', () {
    final e = newEngine();
    var s = holdSet(e, 'TRAIN', 'EEEEEEE');
    s.heldFor = 3;
    e.submitWord(Side.you, s.tiles.toList());
    expect(e.you.combo, 1);

    e.tick(0.016); // the next set comes in reserved for you
    final next = e.sets.firstWhere((x) => x.reservedFor == Side.you);
    expect(next.isCatchableBy(Side.rival), isFalse);
    e.catchSet(Side.you, next);
    expect(next.caughtWithPriority, isTrue);

    // Solve it with a word the dictionary finds.
    final plan = dict.findWords(next.tiles, e.you.hand).first;
    next.heldFor = 3;
    expect(e.submitWord(Side.you, plan.tiles), SubmitResult.scored);
    expect(e.you.combo, 2);
    expect(e.you.words.last.total, plan.points * 2);
  });

  test('letting the priority window pass ends the combo', () {
    final e = newEngine();
    final s = holdSet(e, 'TRAIN', 'EEEEEEE');
    s.heldFor = 3;
    e.submitWord(Side.you, s.tiles.toList());
    expect(e.you.combo, 1);
    for (var i = 0; i < 20; i++) {
      e.tick(0.1);
    }
    expect(e.sets.any((x) => x.reservedFor == Side.you), isFalse);
    expect(e.you.combo, 0);
  });

  test('up to 4 sets on screen, 2 at the start', () {
    final e = newEngine();
    e.rivalActive = false;
    var most = 0;
    for (var i = 0; i < 300; i++) {
      e.tick(0.1);
      if (i < 50) expect(e.sets.length, lessThanOrEqualTo(2));
      most = max(most, e.sets.length);
    }
    expect(most, lessThanOrEqualTo(4));
  });

  test('every set rises from the bottom', () {
    final e = newEngine(seed: 5);
    final seen = <int>{};
    for (var i = 0; i < 400; i++) {
      e.tick(0.1);
      for (final s in e.sets) {
        expect(s.vy, lessThan(0));
        if (seen.add(s.id)) expect(s.y, greaterThan(e.height - s.radius - 20));
      }
    }
    expect(seen.length, greaterThan(5));
  });

  test('a free set takes about 10 seconds to rise through the screen', () {
    final e = newEngine(seed: 2)..rivalActive = false;
    final lastAge = <int, double>{};
    final left = <double>[];
    for (var i = 0; i < 900; i++) {
      e.tick(0.05);
      final now = {for (final s in e.sets) s.id: s.age};
      for (final id in lastAge.keys) {
        if (!now.containsKey(id)) left.add(lastAge[id]!);
      }
      lastAge
        ..clear()
        ..addAll(now);
    }
    expect(left, isNotEmpty);
    for (final age in left) {
      expect(age, inInclusiveRange(9.8, 10.3));
    }
  });

  test('bubbles never overlap, with Bolt playing', () {
    for (final seed in [1, 4, 9]) {
      final e = newEngine(seed: seed);
      for (var i = 0; i < 1500; i++) {
        e.tick(1 / 60);
        for (var a = 0; a < e.sets.length; a++) {
          for (var b = a + 1; b < e.sets.length; b++) {
            final p = e.sets[a], q = e.sets[b];
            final d = sqrt(pow(p.x - q.x, 2) + pow(p.y - q.y, 2));
            expect(d, greaterThanOrEqualTo(p.radius + q.radius - 0.5),
                reason: 'seed $seed, tick $i');
          }
        }
      }
    }
  });

  test('remove last tile takes back only the last picked tile', () {
    final e = newEngine()..rivalActive = false;
    final s = holdSet(e, 'TRAIN', 'EEEEEEE');
    for (final t in s.tiles.take(3)) {
      e.toggleTile(t);
    }
    expect(e.draftWord, 'TRA');
    e.removeLastTile();
    expect(e.draftWord, 'TR');
    expect(e.isInDraft(s.tiles[2]), isFalse);
    e
      ..removeLastTile()
      ..removeLastTile()
      ..removeLastTile();
    expect(e.draft, isEmpty);
  });

  test('a found word pops the bubble and shows the word', () {
    final e = newEngine();
    final s = holdSet(e, 'TRAIN', 'EEEEEEE');
    e.submitWord(Side.you, s.tiles.toList());
    expect(e.pops.single.word, 'TRAIN');
    expect(e.pops.single.side, Side.you);
    expect(e.sets.contains(s), isFalse);
    for (var i = 0; i < 20; i++) {
      e.tick(0.1);
    }
    expect(e.pops, isEmpty);
  });

  test('every new set can make a word', () {
    final e = newEngine(seed: 3);
    for (var i = 0; i < 400; i++) {
      e.tick(0.1);
      for (final s in e.sets) {
        expect(dict.findWords(s.tiles, const []), isNotEmpty, reason: s.tiles.join());
      }
    }
  });

  test('a full round with Bolt ends with a winner or a tie', () {
    for (final seed in [1, 2, 3]) {
      final e = newEngine(seed: seed);
      while (e.phase == RoundPhase.playing) {
        e.tick(1 / 30);
      }
      expect(e.timeLeft, 0);
      expect(e.rival.words, isNotEmpty);
      expect(e.rival.score, e.rival.words.fold(0, (a, w) => a + w.total));
    }
  });

  test('the dictionary finds words using set and hand letters', () {
    final f = TileFactory(Random(1));
    final set = 'TR'.split('').map(f.make).toList();
    final hand = 'AIN'.split('').map(f.make).toList();
    final words = dict.findWords(set, hand).map((p) => p.word).toSet();
    expect(words, contains('TRAIN'));
    expect(words, isNot(contains('AIN'))); // uses no set letters
  });
}
