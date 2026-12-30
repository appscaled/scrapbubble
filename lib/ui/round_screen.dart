import 'dart:math';

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../game/dictionary.dart';
import '../game/letters.dart';
import '../game/rival_brain.dart';
import '../game/round_engine.dart';
import '../game/scrap_bubble_game.dart';
import '../online/round_record.dart';
import '../online/score_service.dart';
import 'palette.dart';
import 'widgets.dart';

/// One Classic round against Bolt.
class RoundScreen extends StatefulWidget {
  const RoundScreen({super.key, required this.dictionary, required this.level});

  final WordDictionary dictionary;
  final RivalLevel level;

  @override
  State<RoundScreen> createState() => _RoundScreenState();
}

class _RoundScreenState extends State<RoundScreen> {
  late RoundEngine _engine;
  late ScrapBubbleGame _game;
  int _round = 0;

  /// Whether this round's score has reached the server; null until it ends.
  final ValueNotifier<SaveState?> _saveState = ValueNotifier(null);

  @override
  void initState() {
    super.initState();
    _newRound();
  }

  void _newRound() {
    _engine = RoundEngine(dictionary: widget.dictionary, rivalLevel: widget.level);
    _engine.addListener(_saveWhenOver);
    _game = ScrapBubbleGame(_engine);
    _round++;
    _saveState.value = null;
  }

  /// Sends the score once, when the round ends.
  Future<void> _saveWhenOver() async {
    if (!ScoreService.supported) return;
    if (_engine.phase != RoundPhase.over || _saveState.value != null) return;
    final round = _round;
    _saveState.value = SaveState.saving;
    final result = await ScoreService.instance.save(RoundRecord.fromEngine(_engine, widget.level));
    // The player may have left or started another round in the meantime.
    if (mounted && round == _round) _saveState.value = result;
  }

  @override
  void dispose() {
    _engine.dispose();
    _saveState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Stack(
              children: [
                Column(
                  children: [
                    _Hud(engine: _engine),
                    Expanded(
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTapDown: (d) => _engine.tapAt(d.localPosition.dx, d.localPosition.dy),
                              child: GameWidget(key: ValueKey(_round), game: _game),
                            ),
                          ),
                          Positioned(left: 0, right: 0, bottom: 0, child: _Composer(engine: _engine)),
                        ],
                      ),
                    ),
                    _HandPanel(engine: _engine),
                  ],
                ),
                ListenableBuilder(
                  listenable: _engine,
                  builder: (context, _) {
                    if (_engine.phase == RoundPhase.over) {
                      return _Results(
                        engine: _engine,
                        saveState: _saveState,
                        onAgain: () => setState(() {
                          _engine.dispose();
                          _newRound();
                        }),
                        onHome: () => Navigator.of(context).pop(),
                      );
                    }
                    if (_engine.paused) {
                      return _PauseCover(
                        onResume: _engine.togglePause,
                        onQuit: () => Navigator.of(context).pop(),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Hud extends StatelessWidget {
  const _Hud({required this.engine});

  final RoundEngine engine;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: engine,
      builder: (context, _) {
        final secs = engine.timeLeft.ceil();
        final clock = '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}';
        final youPriority = engine.sets.any((s) => s.reservedFor == Side.you);
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: _stat('Score', '${engine.you.score}', Palette.text)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: secs <= 10 ? Palette.magenta : Palette.cyan,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [BoxShadow(color: Palette.cyan.withValues(alpha: 0.4), blurRadius: 14)],
                    ),
                    child: Text(clock,
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w800, color: Palette.background)),
                  ),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        _stat('Combo', 'x${max(1, engine.you.combo)}', Palette.magenta, end: true),
                        IconButton(
                          tooltip: 'Pause',
                          onPressed: engine.togglePause,
                          icon: const Icon(Icons.pause_rounded, color: Palette.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _chip(youPriority ? 'You · priority' : 'You · ${engine.you.score}',
                      youPriority ? Palette.lime : Palette.line, youPriority ? Palette.lime : Palette.textSoft),
                  const SizedBox(width: 8),
                  _chip('Bolt · ${engine.rival.score}',
                      engine.rival.held != null ? Palette.magenta : Palette.line, Palette.textSoft),
                ],
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 16,
                child: Text(
                  engine.rivalNews ?? "Bolt's hand is hidden. Only yours shows.",
                  style: const TextStyle(fontSize: 12, color: Palette.textMuted),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _stat(String label, String value, Color color, {bool end = false}) {
    return Column(
      crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(),
            style: const TextStyle(fontSize: 11, letterSpacing: 1.3, color: Palette.textMuted)),
        Text(value, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: color)),
      ],
    );
  }

  Widget _chip(String text, Color border, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          border: Border.all(color: border, width: 1.5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(text, style: TextStyle(fontSize: 12, color: color)),
      ),
    );
  }
}

/// The word composer, shown over the bottom of the play area while you
/// hold a bubble.
class _Composer extends StatelessWidget {
  const _Composer({required this.engine});

  final RoundEngine engine;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: engine,
      builder: (context, _) {
        final held = engine.you.held;
        if (held == null) return const SizedBox.shrink();
        return Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          decoration: BoxDecoration(
            color: Palette.panel.withValues(alpha: 0.96),
            border: const Border(top: BorderSide(color: Palette.lime, width: 1.5)),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _composer(held),
          ),
        );
      },
    );
  }

  List<Widget> _composer(LetterSet held) {
    final left = max(0.0, engine.rules.holdSeconds - held.heldFor);
    final fast = held.heldFor < engine.rules.fastSeconds;
    final warn = left <= engine.rules.warnSeconds;
    return [
      Row(
        children: [
          SizedBox(
            width: 44,
            height: 44,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: left / engine.rules.holdSeconds,
                  strokeWidth: 4,
                  color: warn ? Palette.red : Palette.lime,
                  backgroundColor: Palette.line,
                ),
                Text(left.toStringAsFixed(1),
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: warn ? Palette.red : null)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: engine.draft.isEmpty
                ? const Text('Tap letters to spell a word',
                    style: TextStyle(color: Palette.textMuted))
                : Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final t in engine.draft)
                        LetterTile(
                          letter: t.letter,
                          color: Palette.lime,
                          size: 34,
                          filled: true,
                          onTap: () => engine.toggleTile(t),
                        ),
                    ],
                  ),
          ),
          if (fast)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                border: Border.all(color: Palette.lime),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text('Fast x1.5', style: TextStyle(fontSize: 11, color: Palette.lime)),
            ),
        ],
      ),
      const SizedBox(height: 10),
      _label('From the bubble · use at least ${engine.rules.minSetLetters}'),
      _tileRow(engine, held.tiles, Palette.lime, enabled: true),
      const SizedBox(height: 10),
      Row(
        children: [
          OutlinedButton(
            onPressed: engine.draft.isEmpty ? null : engine.clearDraft,
            child: const Text('Clear'),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: engine.draft.isEmpty ? null : engine.removeLastTile,
            child: const Icon(Icons.backspace_outlined, size: 20, semanticLabel: 'Remove last tile'),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Palette.lime,
                foregroundColor: Palette.background,
                textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              onPressed: engine.draft.isEmpty ? null : engine.submitDraft,
              child: Text(engine.draft.isEmpty ? 'Submit' : 'Submit ${engine.draftWord}'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
    ];
  }

}

/// Your hand. Its tiles can be tapped while you hold a bubble.
class _HandPanel extends StatelessWidget {
  const _HandPanel({required this.engine});

  final RoundEngine engine;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: engine,
      builder: (context, _) {
        final held = engine.you.held;
        return Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          color: held != null ? Palette.panel : Colors.transparent,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label('Your hand'),
              _tileRow(engine, engine.you.hand, Palette.handBorder, enabled: held != null),
              const SizedBox(height: 8),
              SizedBox(
                height: 18,
                child: Text(
                  engine.message ?? (held == null ? 'Tap a bubble to catch it.' : 'Tap tiles from the bubble and your hand.'),
                  style: TextStyle(
                    fontSize: 13,
                    color: engine.message != null ? Palette.magenta : Palette.textMuted,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

Widget _label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text.toUpperCase(),
          style: const TextStyle(fontSize: 11, letterSpacing: 1.2, color: Palette.textMuted)),
    );

Widget _tileRow(RoundEngine engine, List<Tile> tiles, Color color, {required bool enabled}) {
  return LayoutBuilder(builder: (context, c) {
    final size = min(46.0, (c.maxWidth - 6 * 7) / 7);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final t in tiles)
          LetterTile(
            letter: t.letter,
            color: color,
            size: size,
            dim: engine.isInDraft(t),
            onTap: enabled ? () => engine.toggleTile(t) : null,
          ),
      ],
    );
  });
}

class _Results extends StatelessWidget {
  const _Results({
    required this.engine,
    required this.saveState,
    required this.onAgain,
    required this.onHome,
  });

  final RoundEngine engine;
  final ValueNotifier<SaveState?> saveState;
  final VoidCallback onAgain;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final w = engine.winner;
    final title = switch (w) {
      Side.you => 'You win!',
      Side.rival => 'Bolt wins',
      null => "It's a tie",
    };
    final you = engine.you;
    return Container(
      color: Palette.background.withValues(alpha: 0.97),
      padding: const EdgeInsets.all(24),
      child: ListView(
        children: [
          const SizedBox(height: 20),
          Text(title,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  color: w == Side.rival ? Palette.magenta : Palette.lime)),
          const SizedBox(height: 20),
          Row(
            children: [
              _score('You', you.score, Palette.lime),
              _score('Bolt', engine.rival.score, Palette.magenta),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Best combo x${max(1, you.bestCombo)} · Fast words ${you.fastWords} of ${you.words.length}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Palette.textSoft),
          ),
          ValueListenableBuilder<SaveState?>(
            valueListenable: saveState,
            builder: (context, state, _) => state == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      switch (state) {
                        SaveState.saving => 'Saving your score…',
                        SaveState.saved => 'Score saved',
                        SaveState.waiting => 'Score not sent yet. Keep the game open until you are back online.',
                        SaveState.failed => 'Could not save this score',
                      },
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12, color: Palette.textMuted),
                    ),
                  ),
          ),
          const SizedBox(height: 20),
          ..._wordList('Your words', you.words, Palette.lime),
          ..._wordList("Bolt's words", engine.rival.words, Palette.magenta),
          const SizedBox(height: 4),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Palette.lime,
              foregroundColor: Palette.background,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            onPressed: onAgain,
            child: const Text('Play again', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ),
          const SizedBox(height: 10),
          OutlinedButton(onPressed: onHome, child: const Text('Home')),
        ],
      ),
    );
  }

  /// One player's scored words, each with how its score was made.
  List<Widget> _wordList(String title, List<ScoredWord> words, Color color) => [
        Text(title.toUpperCase(),
            style: const TextStyle(fontSize: 11, letterSpacing: 1.2, color: Palette.textMuted)),
        const SizedBox(height: 6),
        if (words.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 3),
            child: Text('No words', style: TextStyle(color: Palette.textMuted)),
          ),
        for (final word in words)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Expanded(
                    child: Text(word.word,
                        style: TextStyle(fontWeight: FontWeight.w700, color: color))),
                Text(
                  '${word.base}${word.fast ? ' x1.5' : ''} x${word.combo} = ${word.total}',
                  style: const TextStyle(color: Palette.textSoft),
                ),
              ],
            ),
          ),
        const SizedBox(height: 20),
      ];

  Widget _score(String name, int score, Color color) => Expanded(
        child: Column(
          children: [
            Text(name, style: const TextStyle(color: Palette.textMuted)),
            Text('$score', style: TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: color)),
          ],
        ),
      );
}

class _PauseCover extends StatelessWidget {
  const _PauseCover({required this.onResume, required this.onQuit});

  final VoidCallback onResume;
  final VoidCallback onQuit;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Palette.background.withValues(alpha: 0.9),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Paused', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900)),
          const SizedBox(height: 20),
          FilledButton(onPressed: onResume, child: const Text('Resume')),
          const SizedBox(height: 10),
          OutlinedButton(onPressed: onQuit, child: const Text('Quit round')),
        ],
      ),
    );
  }
}
