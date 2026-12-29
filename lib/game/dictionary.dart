import 'dart:typed_data';

import 'letters.dart';

/// A found word, with which tiles it uses.
class WordPlan {
  WordPlan(this.word, this.tiles, this.setLettersUsed);

  final String word;
  final List<Tile> tiles;
  final int setLettersUsed;

  int get points => tiles.fold(0, (sum, t) => sum + t.points);
}

/// The English word list (ENABLE plus modern words, minus blocked ones),
/// held in memory.
class WordDictionary {
  WordDictionary._(this._words, this._set, this._masks);

  /// Builds the dictionary from text with one word per line. Words in [extra]
  /// are added and words in [blocked] are left out, even if [extra] has them.
  factory WordDictionary.fromText(String text, {String extra = '', String blocked = ''}) {
    final set = {..._parse(text), ..._parse(extra)}..removeAll(_parse(blocked));
    final words = set.toList();
    final masks = Int32List(words.length);
    for (var i = 0; i < words.length; i++) {
      masks[i] = _mask(words[i]);
    }
    return WordDictionary._(words, set, masks);
  }

  /// The playable words in [text]; comments and blank lines are skipped.
  static Set<String> _parse(String text) => {
    for (final line in text.split('\n'))
      if (line.trim().toUpperCase() case final w
          when w.length >= 2 && w.length <= 15 && _isLetters(w))
        w,
  };

  final List<String> _words;
  final Set<String> _set;
  final Int32List _masks;

  int get length => _words.length;

  bool contains(String word) => _set.contains(word.toUpperCase());

  /// A random word whose length is between [minLen] and [maxLen].
  String randomWord(int Function(int max) nextInt, int minLen, int maxLen) {
    while (true) {
      final w = _words[nextInt(_words.length)];
      if (w.length >= minLen && w.length <= maxLen) return w;
    }
  }

  /// Every word that can be made from [setTiles] plus [handTiles], using at
  /// least [minSetLetters] letters from the set. Set letters are used first,
  /// so each plan uses as few hand tiles as it can.
  List<WordPlan> findWords(
    List<Tile> setTiles,
    List<Tile> handTiles, {
    int minSetLetters = 2,
    int minLength = 2,
  }) {
    final setCount = List<int>.filled(26, 0);
    final allCount = List<int>.filled(26, 0);
    for (final t in setTiles) {
      setCount[_idx(t.letter)]++;
      allCount[_idx(t.letter)]++;
    }
    for (final t in handTiles) {
      allCount[_idx(t.letter)]++;
    }
    var available = 0;
    for (var i = 0; i < 26; i++) {
      if (allCount[i] > 0) available |= 1 << i;
    }
    final maxLen = setTiles.length + handTiles.length;
    final plans = <WordPlan>[];
    final need = List<int>.filled(26, 0);
    for (var i = 0; i < _words.length; i++) {
      if (_masks[i] & ~available != 0) continue;
      final w = _words[i];
      if (w.length > maxLen || w.length < minLength) continue;
      need.fillRange(0, 26, 0);
      var ok = true;
      for (var c = 0; c < w.length; c++) {
        final k = w.codeUnitAt(c) - 65;
        if (++need[k] > allCount[k]) {
          ok = false;
          break;
        }
      }
      if (!ok) continue;
      var fromSet = 0;
      for (var k = 0; k < 26; k++) {
        fromSet += need[k] < setCount[k] ? need[k] : setCount[k];
      }
      if (fromSet < minSetLetters) continue;
      plans.add(WordPlan(w, _pickTiles(w, setTiles, handTiles), fromSet));
    }
    return plans;
  }

  static List<Tile> _pickTiles(String word, List<Tile> setTiles, List<Tile> handTiles) {
    final setLeft = [...setTiles];
    final handLeft = [...handTiles];
    final picked = <Tile>[];
    for (var c = 0; c < word.length; c++) {
      final letter = word[c];
      var i = setLeft.indexWhere((t) => t.letter == letter);
      if (i >= 0) {
        picked.add(setLeft.removeAt(i));
      } else {
        i = handLeft.indexWhere((t) => t.letter == letter);
        picked.add(handLeft.removeAt(i));
      }
    }
    return picked;
  }

  static bool _isLetters(String w) {
    for (var i = 0; i < w.length; i++) {
      final c = w.codeUnitAt(i);
      if (c < 65 || c > 90) return false;
    }
    return true;
  }

  static int _idx(String letter) => letter.codeUnitAt(0) - 65;

  static int _mask(String w) {
    var m = 0;
    for (var i = 0; i < w.length; i++) {
      m |= 1 << (w.codeUnitAt(i) - 65);
    }
    return m;
  }
}
