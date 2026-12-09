// Pure-Dart logic for turning feature matches into piece positions.
// Kept free of OpenCV and Flutter so it can be unit-tested anywhere.

import 'dart:math' as math;

/// Puzzles with fewer pieces than this (e.g. toddler puzzles) rarely sit on a
/// regular grid, so the app highlights an area instead of a row and column.
const int minPiecesForGrid = 12;

class GridSize {
  const GridSize(this.rows, this.cols);

  final int rows;
  final int cols;

  int get count => rows * cols;

  @override
  String toString() => '${rows}x$cols';
}

/// Infers rows × columns from the piece count and the reference image's
/// aspect ratio (width / height).
GridSize inferGrid(int pieceCount, double aspectRatio) {
  if (pieceCount < 1) {
    throw ArgumentError.value(pieceCount, 'pieceCount', 'must be at least 1');
  }
  if (aspectRatio <= 0) {
    throw ArgumentError.value(aspectRatio, 'aspectRatio', 'must be positive');
  }
  var best = GridSize(1, pieceCount);
  var bestError = double.infinity;
  for (var cols = 1; cols <= pieceCount; cols++) {
    final rows = (pieceCount / cols).round();
    if (rows < 1) continue;
    final countError = (rows * cols - pieceCount).abs() / pieceCount;
    final aspectError = math.log((cols / rows) / aspectRatio).abs();
    // Matching the piece count matters more than matching the aspect ratio.
    final error = countError * 4 + aspectError;
    if (error < bestError) {
      bestError = error;
      best = GridSize(rows, cols);
    }
  }
  return best;
}

/// One good feature match between the piece photo and the reference.
class MatchPoint {
  const MatchPoint(this.x, this.y, this.angleDelta);

  /// Position of the matched feature in the reference image, in pixels.
  final double x;
  final double y;

  /// Piece keypoint angle minus reference keypoint angle, in degrees.
  final double angleDelta;
}

/// A possible position for the piece.
class Candidate {
  const Candidate({
    required this.centerX,
    required this.centerY,
    required this.boxLeft,
    required this.boxTop,
    required this.boxWidth,
    required this.boxHeight,
    required this.score,
    required this.rotationCcw,
    required this.row,
    required this.col,
  });

  /// Centre and highlight box, as fractions (0–1) of the reference size.
  final double centerX;
  final double centerY;
  final double boxLeft;
  final double boxTop;
  final double boxWidth;
  final double boxHeight;

  /// Number of feature matches supporting this position.
  final int score;

  /// Turn the piece anticlockwise by this many degrees: 0, 90, 180 or 270.
  final int rotationCcw;

  /// Zero-based grid cell containing the centre.
  final int row;
  final int col;
}

/// Groups matches into up to [maxCandidates] positions, best first.
List<Candidate> rankCandidates(
  List<MatchPoint> points, {
  required double width,
  required double height,
  required GridSize grid,
  bool snapToGrid = true,
  int maxCandidates = 3,
  int minScore = 4,
}) {
  final cellW = width / grid.cols;
  final cellH = height / grid.rows;
  final remaining = List<MatchPoint>.of(points);
  final result = <Candidate>[];

  int colOf(double x) => (x / cellW).floor().clamp(0, grid.cols - 1);
  int rowOf(double y) => (y / cellH).floor().clamp(0, grid.rows - 1);

  while (result.length < maxCandidates && remaining.length >= minScore) {
    // 1. Vote: which cell holds the most matches?
    final votes = <int, List<MatchPoint>>{};
    for (final pt in remaining) {
      final key = rowOf(pt.y) * grid.cols + colOf(pt.x);
      votes.putIfAbsent(key, () => []).add(pt);
    }
    final bestCell = votes.values.reduce((a, b) => a.length >= b.length ? a : b);

    // 2. Centre on those matches, then gather every match within ~one piece.
    var cx = _median(bestCell.map((p) => p.x));
    var cy = _median(bestCell.map((p) => p.y));
    final members = remaining
        .where((p) => (p.x - cx).abs() <= 0.75 * cellW && (p.y - cy).abs() <= 0.75 * cellH)
        .toList();
    if (members.length < minScore) break;
    cx = _median(members.map((p) => p.x));
    cy = _median(members.map((p) => p.y));
    remaining.removeWhere(members.contains);

    // 3. Rotation: majority vote over quarter turns.
    final bins = List<int>.filled(4, 0);
    for (final m in members) {
      bins[quarterTurn(m.angleDelta) ~/ 90]++;
    }
    var bestBin = 0;
    for (var i = 1; i < 4; i++) {
      if (bins[i] > bins[bestBin]) bestBin = i;
    }

    final row = rowOf(cy);
    final col = colOf(cx);
    final double left;
    final double top;
    if (snapToGrid) {
      left = col * cellW;
      top = row * cellH;
    } else {
      left = (cx - cellW / 2).clamp(0.0, math.max(0.0, width - cellW));
      top = (cy - cellH / 2).clamp(0.0, math.max(0.0, height - cellH));
    }

    result.add(Candidate(
      centerX: cx / width,
      centerY: cy / height,
      boxLeft: left / width,
      boxTop: top / height,
      boxWidth: cellW / width,
      boxHeight: cellH / height,
      score: members.length,
      rotationCcw: bestBin * 90,
      row: row,
      col: col,
    ));
  }
  return result;
}

/// Rounds an angle to the nearest quarter turn: 0, 90, 180 or 270.
int quarterTurn(double degrees) {
  final normalised = ((degrees % 360) + 360) % 360;
  return (((normalised + 45) ~/ 90) % 4) * 90;
}

/// True when the best candidate clearly beats the runner-up.
bool isConfident(List<Candidate> candidates) {
  if (candidates.isEmpty) return false;
  if (candidates.length == 1) return true;
  return candidates[0].score >= 2 * candidates[1].score;
}

/// Plain-language instruction for turning the piece.
String rotationLabel(int rotationCcw) {
  switch (rotationCcw) {
    case 0:
      return 'Already the right way round';
    case 90:
      return 'Turn it 90° anticlockwise';
    case 180:
      return 'Turn it upside down (180°)';
    case 270:
      return 'Turn it 90° clockwise';
    default:
      throw ArgumentError.value(rotationCcw, 'rotationCcw');
  }
}

double _median(Iterable<double> values) {
  final sorted = values.toList()..sort();
  final mid = sorted.length ~/ 2;
  return sorted.length.isOdd ? sorted[mid] : (sorted[mid - 1] + sorted[mid]) / 2;
}
