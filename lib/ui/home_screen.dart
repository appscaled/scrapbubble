import 'package:material_ui/material_ui.dart';

import '../game/dictionary.dart';
import '../game/rival_brain.dart';
import 'palette.dart';
import 'round_screen.dart';
import 'widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.dictionary});

  final WordDictionary dictionary;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  RivalLevel _level = RivalLevel.medium;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 24),
                const Logo(),
                const SizedBox(height: 28),
                const Text('How to play', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                for (final line in const [
                  'Bubbles of letters drift across the screen. Tap one to catch it.',
                  'You have 5 seconds to make a word. Use at least 2 letters from the bubble, plus any tiles from your hand.',
                  'Words made in under 2 seconds score 1.5 times the tile total.',
                  'Score and the next bubble is yours alone for a moment. Catch it to grow your combo, up to x5.',
                  "No word in 5 seconds and the bubble floats free again. Beat Bolt's score in 90 seconds.",
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(line, style: const TextStyle(color: Palette.textSoft, height: 1.4)),
                  ),
                const SizedBox(height: 20),
                const Text('Bolt plays', style: TextStyle(color: Palette.textMuted)),
                const SizedBox(height: 8),
                SegmentedButton<RivalLevel>(
                  segments: const [
                    ButtonSegment(value: RivalLevel.easy, label: Text('Easy')),
                    ButtonSegment(value: RivalLevel.medium, label: Text('Medium')),
                    ButtonSegment(value: RivalLevel.hard, label: Text('Hard')),
                  ],
                  selected: {_level},
                  onSelectionChanged: (v) => setState(() => _level = v.first),
                ),
                const SizedBox(height: 28),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Palette.lime,
                    foregroundColor: Palette.background,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => RoundScreen(dictionary: widget.dictionary, level: _level),
                  )),
                  child: const Text('Play Classic vs Bolt'),
                ),
                const SizedBox(height: 16),
                Text(
                  'Prototype · ${widget.dictionary.length} words from the ENABLE list',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Palette.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
