import 'package:flutter/services.dart';

/// Short meanings for words, from `assets/words/definitions.txt`.
class Definitions {
  Definitions.fromText(String text) : _text = '\n$text';

  /// The bundled definitions. Loaded the first time they are needed, so they
  /// don't slow the game's start.
  static final Future<Definitions> bundled =
      rootBundle.loadString('assets/words/definitions.txt', cache: false).then(Definitions.fromText);

  /// One "word, tab, meaning" per line. Only a few words are looked up per
  /// round, so searching the text is cheaper than building a map of it.
  final String _text;

  /// The meaning of [word], or null if there is none. A form such as TRAINS
  /// gets its base word's meaning, with the base word in front.
  String? lookup(String word) {
    final entry = _entry(word.toLowerCase());
    if (entry == null || !entry.startsWith('=')) return entry;
    final base = entry.substring(1);
    final meaning = _entry(base);
    return meaning == null ? null : '$base: $meaning';
  }

  String? _entry(String word) {
    final key = '\n$word\t';
    final at = _text.indexOf(key);
    if (at < 0) return null;
    final start = at + key.length;
    final end = _text.indexOf('\n', start);
    return _text.substring(start, end < 0 ? _text.length : end).trim();
  }
}
