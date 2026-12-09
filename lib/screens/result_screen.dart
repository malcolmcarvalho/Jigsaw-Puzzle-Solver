import 'dart:io';

import 'package:flutter/material.dart';

import '../core/locator_math.dart';
import '../models/puzzle.dart';
import '../vision/piece_locator.dart';

/// Shows where the piece goes: highlighted on the reference, plus rotation.
class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    required this.puzzle,
    required this.referencePath,
    required this.piecePath,
    required this.result,
  });

  final Puzzle puzzle;
  final String referencePath;
  final String piecePath;
  final LocateResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final candidates = result.candidates;
    final shown = result.confident ? candidates.take(1).toList() : candidates;

    return Scaffold(
      appBar: AppBar(title: const Text('Result')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: InteractiveViewer(
              maxScale: 6,
              child: AspectRatio(
                aspectRatio: result.referenceWidth / result.referenceHeight,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.file(File(referencePath), fit: BoxFit.fill),
                    CustomPaint(
                      painter: _MatchPainter(
                        candidates: shown,
                        numbered: shown.length > 1,
                        best: theme.colorScheme.primary,
                        other: theme.colorScheme.tertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(File(piecePath), width: 72, height: 72, fit: BoxFit.cover),
              ),
              const SizedBox(width: 16),
              Expanded(child: _summary(theme, shown)),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            '${result.goodMatches} feature matches · ${result.pieceFeatures} features on the piece '
            '· grid ${result.grid}',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _summary(ThemeData theme, List<Candidate> shown) {
    if (shown.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('No match found', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text(
            'Try again with the piece on a plain background, in good light and without glare. '
            'Pieces with very little detail (sky, water) are hard to match from the box cover.',
          ),
        ],
      );
    }
    if (shown.length == 1) {
      final c = shown.first;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Found it', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(_position(c)),
          Text(rotationLabel(c.rotationCcw)),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Not sure: check these ${shown.length} spots', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        for (var i = 0; i < shown.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text('${i + 1}. ${_position(shown[i])}. ${rotationLabel(shown[i].rotationCcw)}.'),
          ),
      ],
    );
  }

  String _position(Candidate c) => result.gridReliable
      ? 'Row ${c.row + 1}, column ${c.col + 1} (from the top left)'
      : 'In the highlighted area';
}

class _MatchPainter extends CustomPainter {
  _MatchPainter({
    required this.candidates,
    required this.numbered,
    required this.best,
    required this.other,
  });

  final List<Candidate> candidates;
  final bool numbered;
  final Color best;
  final Color other;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < candidates.length; i++) {
      final c = candidates[i];
      final color = i == 0 ? best : other;
      final rect = Rect.fromLTWH(
        c.boxLeft * size.width,
        c.boxTop * size.height,
        c.boxWidth * size.width,
        c.boxHeight * size.height,
      );
      canvas.drawRect(rect, Paint()..color = color.withValues(alpha: 0.18));
      canvas.drawRect(
        rect,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      if (numbered) {
        final label = TextPainter(
          text: TextSpan(
            text: '${i + 1}',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final center = rect.topLeft + const Offset(14, 14);
        canvas.drawCircle(center, 12, Paint()..color = color);
        label.paint(canvas, center - Offset(label.width / 2, label.height / 2));
      }
    }
  }

  @override
  bool shouldRepaint(_MatchPainter old) =>
      old.candidates != candidates || old.best != best || old.other != other;
}
