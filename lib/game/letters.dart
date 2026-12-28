import 'dart:math';

/// Points per letter, on Scrap Bubble's own 1/2/3/5 scale.
const Map<String, int> letterPoints = {
  'A': 1, 'E': 1, 'I': 1, 'L': 1, 'N': 1, 'O': 1, 'R': 1, 'S': 1, 'T': 1, 'U': 1, //
  'C': 2, 'D': 2, 'G': 2, 'H': 2, 'M': 2, 'P': 2, //
  'B': 3, 'F': 3, 'K': 3, 'V': 3, 'W': 3, 'Y': 3, //
  'J': 5, 'Q': 5, 'X': 5, 'Z': 5,
};

int pointsFor(String letter) => letterPoints[letter] ?? 0;

const String vowels = 'AEIOU';

/// How often each letter is drawn for a hand. Roughly English letter
/// frequency, tuned for play. Our own numbers.
const Map<String, int> drawWeights = {
  'E': 11, 'A': 9, 'I': 8, 'O': 7, 'R': 7, 'T': 7, 'N': 7, 'S': 6, 'L': 5,
  'U': 4, 'C': 4, 'D': 4, 'P': 3, 'M': 3, 'H': 3, 'G': 3, 'B': 2, 'F': 2,
  'Y': 2, 'W': 2, 'K': 1, 'V': 1, 'X': 1, 'Z': 1, 'J': 1, 'Q': 1,
};

/// One letter tile. Ids are unique within a round so the composer can tell
/// two tiles with the same letter apart.
class Tile {
  Tile(this.id, this.letter);

  final int id;
  final String letter;

  int get points => pointsFor(letter);

  @override
  String toString() => letter;
}

/// Makes tiles: random draws for hands, and given letters for sets.
class TileFactory {
  TileFactory(this.random);

  final Random random;
  int _nextId = 1;
  late final List<String> _pool = [
    for (final e in drawWeights.entries) for (var i = 0; i < e.value; i++) e.key,
  ];

  Tile make(String letter) => Tile(_nextId++, letter);

  String randomLetter() => _pool[random.nextInt(_pool.length)];

  Tile draw() => make(randomLetter());

  /// Tops [hand] up to [size] tiles and makes sure it has at least 2 vowels.
  void refill(List<Tile> hand, int size) {
    while (hand.length < size) {
      hand.add(draw());
    }
    var vowelCount = hand.where((t) => vowels.contains(t.letter)).length;
    while (vowelCount < 2) {
      final consonants = [
        for (var i = 0; i < hand.length; i++)
          if (!vowels.contains(hand[i].letter)) i,
      ];
      final i = consonants[random.nextInt(consonants.length)];
      hand[i] = make(vowels[random.nextInt(vowels.length)]);
      vowelCount++;
    }
  }
}
