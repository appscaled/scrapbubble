import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'game/dictionary.dart';
import 'ui/home_screen.dart';
import 'ui/palette.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
        ['WordNet'], await rootBundle.loadString('assets/words/WORDNET_LICENSE.txt'));
  });
  // Phones play upright.
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const ScrapBubbleApp());
}

class ScrapBubbleApp extends StatelessWidget {
  const ScrapBubbleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Scrap Bubble',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Palette.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Palette.cyan,
          brightness: Brightness.dark,
          surface: Palette.background,
        ),
      ),
      home: const _Loader(),
    );
  }
}

/// Loads the word list once, then shows the home screen.
class _Loader extends StatefulWidget {
  const _Loader();

  @override
  State<_Loader> createState() => _LoaderState();
}

class _LoaderState extends State<_Loader> {
  late final Future<WordDictionary> _words = _loadWords();

  static Future<WordDictionary> _loadWords() async {
    final [words, extra, blocked] = await Future.wait([
      rootBundle.loadString('assets/words/enable1.txt'),
      rootBundle.loadString('assets/words/extra.txt'),
      rootBundle.loadString('assets/words/blocked.txt'),
    ]);
    return WordDictionary.fromText(words, extra: extra, blocked: blocked);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<WordDictionary>(
      future: _words,
      builder: (context, snap) {
        if (snap.hasError) {
          return Scaffold(body: Center(child: Text('Could not load the word list: ${snap.error}')));
        }
        if (!snap.hasData) {
          return const Scaffold(
            body: Center(child: Text('Loading words…', style: TextStyle(color: Palette.textMuted))),
          );
        }
        return HomeScreen(dictionary: snap.data!);
      },
    );
  }
}
