import 'package:flutter/material.dart';

import 'screens/library_screen.dart';
import 'services/puzzle_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await PuzzleStore.open();
  runApp(JigsawApp(store: store));
}

class JigsawApp extends StatelessWidget {
  const JigsawApp({super.key, required this.store});

  final PuzzleStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Jigsaw Puzzle Solver',
      theme: ThemeData(colorSchemeSeed: Colors.deepOrange, useMaterial3: true),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.deepOrange,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: LibraryScreen(store: store),
    );
  }
}
