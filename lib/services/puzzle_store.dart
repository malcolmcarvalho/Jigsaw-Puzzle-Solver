import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../models/puzzle.dart';

/// Stores every added puzzle on the device:
///
///   <app documents>/puzzles/library.json      list of puzzles
///   <app documents>/puzzles/<id>/reference.jpg reference image
class PuzzleStore {
  PuzzleStore._(this._root);

  final Directory _root;

  static Future<PuzzleStore> open() async {
    final docs = await getApplicationDocumentsDirectory();
    final root = Directory(p.join(docs.path, 'puzzles'));
    await root.create(recursive: true);
    return PuzzleStore._(root);
  }

  File get _index => File(p.join(_root.path, 'library.json'));

  String referencePath(Puzzle puzzle) => p.join(_root.path, puzzle.id, 'reference.jpg');

  /// All puzzles, newest first.
  Future<List<Puzzle>> list() async {
    if (!await _index.exists()) return [];
    final decoded = jsonDecode(await _index.readAsString()) as Map<String, dynamic>;
    final puzzles = (decoded['puzzles'] as List<dynamic>)
        .map((e) => Puzzle.fromJson(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return puzzles;
  }

  Future<Puzzle> add({
    required String name,
    required PuzzleMode mode,
    required int pieceCount,
    required String sourceImagePath,
  }) async {
    final puzzle = Puzzle(
      id: const Uuid().v4(),
      name: name,
      mode: mode,
      pieceCount: pieceCount,
      createdAt: DateTime.now(),
    );
    await Directory(p.join(_root.path, puzzle.id)).create(recursive: true);
    await File(sourceImagePath).copy(referencePath(puzzle));
    final puzzles = await list()..add(puzzle);
    await _save(puzzles);
    return puzzle;
  }

  Future<void> rename(Puzzle puzzle, String newName) async {
    final puzzles = await list();
    for (final item in puzzles) {
      if (item.id == puzzle.id) item.name = newName;
    }
    puzzle.name = newName;
    await _save(puzzles);
  }

  Future<void> delete(Puzzle puzzle) async {
    final puzzles = await list()..removeWhere((item) => item.id == puzzle.id);
    await _save(puzzles);
    final dir = Directory(p.join(_root.path, puzzle.id));
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  /// Writes to a temporary file first so a crash never leaves a broken index.
  Future<void> _save(List<Puzzle> puzzles) async {
    final tmp = File('${_index.path}.tmp');
    await tmp.writeAsString(jsonEncode({
      'formatVersion': Puzzle.formatVersion,
      'puzzles': puzzles.map((e) => e.toJson()).toList(),
    }));
    await tmp.rename(_index.path);
  }
}
