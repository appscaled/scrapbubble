import 'package:material_ui/material_ui.dart';

import '../game/dictionary.dart';
import '../game/rival_brain.dart';
import 'how_to_play.dart';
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

  void _play() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => RoundScreen(dictionary: widget.dictionary, level: _level),
    ));
  }

  Future<void> _openHowToPlay() async {
    final play = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const HowToPlayScreen()),
    );
    if (play == true && mounted) _play();
  }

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
                _HowToPlayCard(onTap: _openHowToPlay),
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
                  onPressed: _play,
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

/// The way into the animated How to play.
class _HowToPlayCard extends StatelessWidget {
  const _HowToPlayCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Palette.panel,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Palette.cyan.withValues(alpha: 0.6), width: 1.5),
          ),
          child: const Row(
            children: [
              Icon(Icons.play_circle_fill_rounded, color: Palette.cyan, size: 44),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('How to play', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    SizedBox(height: 2),
                    Text('6 quick animated steps', style: TextStyle(color: Palette.textSoft)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: Palette.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
