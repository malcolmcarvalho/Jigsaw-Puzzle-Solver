import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/puzzle.dart';
import '../services/puzzle_store.dart';

/// Adds a puzzle: name, piece count and the box cover photo.
class NewPuzzleScreen extends StatefulWidget {
  const NewPuzzleScreen({super.key, required this.store});

  final PuzzleStore store;

  @override
  State<NewPuzzleScreen> createState() => _NewPuzzleScreenState();
}

class _NewPuzzleScreenState extends State<NewPuzzleScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _pieces = TextEditingController();
  PuzzleMode _mode = PuzzleMode.boxCover;
  String? _imagePath;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _pieces.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final file = await ImagePicker().pickImage(source: source, maxWidth: 4000, imageQuality: 95);
    if (file != null) setState(() => _imagePath = file.path);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_imagePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a photo of the box cover first.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.store.add(
        name: _name.text.trim(),
        mode: _mode,
        pieceCount: int.parse(_pieces.text.trim()),
        sourceImagePath: _imagePath!,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add puzzle')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<PuzzleMode>(
              segments: const [
                ButtonSegment(value: PuzzleMode.boxCover, label: Text('Box cover')),
                ButtonSegment(
                  value: PuzzleMode.solvedPuzzle,
                  label: Text('Solved puzzle'),
                  enabled: false,
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (s) => setState(() => _mode = s.first),
            ),
            const SizedBox(height: 4),
            Text(
              'Solved puzzle mode is coming in a later version.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Name', border: OutlineInputBorder()),
              textCapitalization: TextCapitalization.sentences,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _pieces,
              decoration: const InputDecoration(
                labelText: 'Number of pieces',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              validator: (v) {
                final n = int.tryParse(v?.trim() ?? '');
                if (n == null || n < 2) return 'Enter the piece count (at least 2)';
                if (n > 5000) return 'Up to 5000 pieces are supported';
                return null;
              },
            ),
            const SizedBox(height: 24),
            Text('Box cover photo', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text(
              'Hold the phone straight above the lid and fill the frame with the picture. '
              'Avoid glare from lamps or windows.',
            ),
            const SizedBox(height: 12),
            if (_imagePath != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(File(_imagePath!), fit: BoxFit.contain),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => _pickImage(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera),
                    label: const Text('Take photo'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickImage(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Gallery'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Save puzzle'),
            ),
          ],
        ),
      ),
    );
  }
}
