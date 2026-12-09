import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/puzzle.dart';
import '../services/puzzle_store.dart';
import '../vision/piece_locator.dart';
import 'result_screen.dart';

/// Shows a puzzle's reference and starts a piece lookup.
class PuzzleScreen extends StatefulWidget {
  const PuzzleScreen({super.key, required this.store, required this.puzzle});

  final PuzzleStore store;
  final Puzzle puzzle;

  @override
  State<PuzzleScreen> createState() => _PuzzleScreenState();
}

class _PuzzleScreenState extends State<PuzzleScreen> {
  bool _busy = false;

  Future<void> _findPiece(ImageSource source) async {
    final file = await ImagePicker().pickImage(source: source, maxWidth: 3000, imageQuality: 95);
    if (file == null) return;
    setState(() => _busy = true);
    try {
      final referencePath = widget.store.referencePath(widget.puzzle);
      final result = await locatePiece(
        referencePath: referencePath,
        piecePath: file.path,
        pieceCount: widget.puzzle.pieceCount,
      );
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ResultScreen(
          puzzle: widget.puzzle,
          referencePath: referencePath,
          piecePath: file.path,
          result: result,
        ),
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lookup failed: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final puzzle = widget.puzzle;
    return Scaffold(
      appBar: AppBar(title: Text(puzzle.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: InteractiveViewer(
              maxScale: 6,
              child: Image.file(File(widget.store.referencePath(puzzle))),
            ),
          ),
          const SizedBox(height: 8),
          Text('${puzzle.mode.label} · ${puzzle.pieceCount} pieces'),
          const SizedBox(height: 24),
          Text('Find a piece', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          const Text(
            'Put the piece picture side up on a plain surface that contrasts with it, '
            'then photograph it from straight above.',
          ),
          const SizedBox(height: 16),
          if (_busy)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text('Looking for the piece…'),
                  ],
                ),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _findPiece(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera),
                    label: const Text('Photograph piece'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _findPiece(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Gallery'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
