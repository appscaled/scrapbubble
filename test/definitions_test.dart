import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scrap_bubble/game/definitions.dart';
import 'package:scrap_bubble/game/dictionary.dart';
import 'package:scrap_bubble/game/round_engine.dart';
import 'package:scrap_bubble/ui/round_screen.dart';

void main() {
  final text = File('assets/words/definitions.txt').readAsStringSync();
  final defs = Definitions.fromText(text);

  test('words, inflected forms and unknown words are looked up', () {
    expect(defs.lookup('TRAIN'), 'a line of railway cars joined together');
    expect(defs.lookup('TRAINS'), 'train: a line of railway cars joined together');
    expect(defs.lookup('RAN'), startsWith('run: '));
    expect(defs.lookup('QXZT'), isNull);
  });

  test('every definition is short and every base word has one', () {
    final lines = text.trim().split('\n');
    final words = {for (final line in lines) line.split('\t').first};
    for (final line in lines) {
      final [word, meaning] = line.trim().split('\t');
      expect(meaning.length, inInclusiveRange(1, 80), reason: word);
      if (meaning.startsWith('=')) {
        expect(words, contains(meaning.substring(1)), reason: word);
      }
    }
  });

  testWidgets('the results screen shows a definition under each word', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final engine = RoundEngine(dictionary: WordDictionary.fromText('train'));
    addTearDown(engine.dispose);
    engine.you.words.add(ScoredWord('TRAINS', 6, true, 2, 18));
    engine.rival.words.add(ScoredWord('QXZT', 6, false, 1, 6));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: RoundResults(
          engine: engine,
          onAgain: () {},
          onHome: () {},
          definitions: SynchronousFuture(defs),
        ),
      ),
    ));
    expect(find.text('train: a line of railway cars joined together'), findsOneWidget);
    expect(find.text('No definition available'), findsOneWidget);
  });
}
