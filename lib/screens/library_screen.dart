import 'dart:io';

import 'package:flutter/material.dart';

import '../models/puzzle.dart';
import '../services/puzzle_store.dart';
import 'new_puzzle_screen.dart';
import 'puzzle_screen.dart';

/// Home screen: every puzzle the user has added.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, required this.store});

  final PuzzleStore store;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  late Future<List<Puzzle>> _puzzles;

  @override
  void initState() {
    super.initState();
    _puzzles = widget.store.list();
  }

  void _reload() => setState(() => _puzzles = widget.store.list());

  Future<void> _addPuzzle() async {
    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => NewPuzzleScreen(store: widget.store)),
    );
    if (added == true) _reload();
  }

  Future<void> _rename(Puzzle puzzle) async {
    final controller = TextEditingController(text: puzzle.name);
    final newName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename puzzle'),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (newName == null || newName.isEmpty) return;
    await widget.store.rename(puzzle, newName);
    _reload();
  }

  Future<void> _delete(Puzzle puzzle) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete "${puzzle.name}"?'),
        content: const Text('The reference photo and all data for this puzzle will be removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.store.delete(puzzle);
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Jigsaw Puzzle Solver')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addPuzzle,
        icon: const Icon(Icons.add),
        label: const Text('Add puzzle'),
      ),
      body: FutureBuilder<List<Puzzle>>(
        future: _puzzles,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Could not load your puzzles: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final puzzles = snapshot.data!;
          if (puzzles.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'No puzzles yet.\nTap "Add puzzle" and photograph the box cover to start.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 96),
            itemCount: puzzles.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final puzzle = puzzles[i];
              return ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(
                    File(widget.store.referencePath(puzzle)),
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox(
                      width: 56,
                      height: 56,
                      child: Icon(Icons.broken_image_outlined),
                    ),
                  ),
                ),
                title: Text(puzzle.name),
                subtitle: Text('${puzzle.mode.label} · ${puzzle.pieceCount} pieces'),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => PuzzleScreen(store: widget.store, puzzle: puzzle),
                )),
                trailing: PopupMenuButton<String>(
                  onSelected: (action) =>
                      action == 'rename' ? _rename(puzzle) : _delete(puzzle),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'rename', child: Text('Rename')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
