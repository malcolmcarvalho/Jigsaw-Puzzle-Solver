// OpenCV pipeline: find a piece photo inside a reference picture.
//
// 1. Load both images, scaled to a working size.
// 2. Cut the piece out of its background (Otsu threshold + largest contour).
// 3. Resize the piece crop to roughly the size one piece has in the reference.
// 4. ORB features + ratio test, then hand matches to locator_math.dart.

import 'dart:isolate';
import 'dart:math' as math;

import 'package:opencv_dart/opencv_dart.dart' as cv;

import '../core/locator_math.dart';

/// Longest side of the reference while matching, in pixels.
const int _referenceMaxSide = 2000;

/// Longest side of the piece photo before cropping, in pixels.
const int _pieceMaxSide = 1200;

class LocateException implements Exception {
  LocateException(this.message);
  final String message;
  @override
  String toString() => message;
}

class LocateResult {
  const LocateResult({
    required this.referenceWidth,
    required this.referenceHeight,
    required this.grid,
    required this.gridReliable,
    required this.candidates,
    required this.pieceFeatures,
    required this.goodMatches,
  });

  final int referenceWidth;
  final int referenceHeight;
  final GridSize grid;

  /// False for small puzzles: show the highlighted area, not row/column.
  final bool gridReliable;

  final List<Candidate> candidates;
  final int pieceFeatures;
  final int goodMatches;

  bool get confident => isConfident(candidates);
}

/// Runs the match on a background isolate so the UI stays responsive.
Future<LocateResult> locatePiece({
  required String referencePath,
  required String piecePath,
  required int pieceCount,
}) {
  return Isolate.run(() => _locate(referencePath, piecePath, pieceCount));
}

LocateResult _locate(String referencePath, String piecePath, int pieceCount) {
  final reference = _loadScaled(referencePath, _referenceMaxSide);
  final piece = _loadScaled(piecePath, _pieceMaxSide);

  final refW = reference.cols;
  final refH = reference.rows;
  final grid = inferGrid(pieceCount, refW / refH);
  final gridReliable = pieceCount >= minPiecesForGrid;

  // Reference features.
  final refGray = cv.cvtColor(reference, cv.COLOR_BGR2GRAY);
  final refOrb = cv.ORB.create(nFeatures: math.max(3000, math.min(pieceCount * 60, 20000)));
  final (refKeypoints, refDescriptors) = refOrb.detectAndCompute(refGray, cv.Mat.empty());

  // Piece: cut out, then scale to about one piece's size in the reference
  // (plus room for tabs) so ORB's scale pyramid can bridge the rest.
  final cut = _cutOutPiece(piece);
  final pieceSidePx = math.max(refW / grid.cols, refH / grid.rows) * 1.4;
  final target = pieceSidePx.clamp(160.0, 900.0);
  final scale = target / math.max(cut.gray.cols, cut.gray.rows);
  final dsize = (
    math.max(1, (cut.gray.cols * scale).round()),
    math.max(1, (cut.gray.rows * scale).round()),
  );
  final pieceGray = cv.resize(cut.gray, dsize, interpolation: cv.INTER_AREA);
  final pieceMask = cut.mask == null
      ? cv.Mat.empty()
      : cv.resize(cut.mask!, dsize, interpolation: cv.INTER_NEAREST);

  final pieceOrb = cv.ORB.create(nFeatures: 1500);
  final (pieceKeypoints, pieceDescriptors) = pieceOrb.detectAndCompute(pieceGray, pieceMask);

  if (pieceDescriptors.isEmpty || refDescriptors.isEmpty) {
    return LocateResult(
      referenceWidth: refW,
      referenceHeight: refH,
      grid: grid,
      gridReliable: gridReliable,
      candidates: const [],
      pieceFeatures: pieceKeypoints.length,
      goodMatches: 0,
    );
  }

  // Match piece → reference, keep matches that clearly beat the runner-up.
  final matcher = cv.BFMatcher.create(type: cv.NORM_HAMMING);
  final knn = matcher.knnMatch(pieceDescriptors, refDescriptors, 2);
  final points = <MatchPoint>[];
  for (final pair in knn) {
    if (pair.length < 2) continue;
    final best = pair[0];
    final second = pair[1];
    if (best.distance < 0.8 * second.distance) {
      final rk = refKeypoints[best.trainIdx];
      final pk = pieceKeypoints[best.queryIdx];
      points.add(MatchPoint(rk.x, rk.y, pk.angle - rk.angle));
    }
  }

  final candidates = rankCandidates(
    points,
    width: refW.toDouble(),
    height: refH.toDouble(),
    grid: grid,
    snapToGrid: gridReliable,
  );

  return LocateResult(
    referenceWidth: refW,
    referenceHeight: refH,
    grid: grid,
    gridReliable: gridReliable,
    candidates: candidates,
    pieceFeatures: pieceKeypoints.length,
    goodMatches: points.length,
  );
}

cv.Mat _loadScaled(String path, int maxSide) {
  final image = cv.imread(path, flags: cv.IMREAD_COLOR);
  if (image.isEmpty) {
    throw LocateException('Could not read the image at $path');
  }
  final longest = math.max(image.cols, image.rows);
  if (longest <= maxSide) return image;
  final s = maxSide / longest;
  return cv.resize(
    image,
    ((image.cols * s).round(), (image.rows * s).round()),
    interpolation: cv.INTER_AREA,
  );
}

class _PieceCut {
  _PieceCut(this.gray, this.mask);
  final cv.Mat gray;
  final cv.Mat? mask;
}

/// Separates the piece from a plain, contrasting background. Falls back to
/// the whole photo if no clear piece outline is found.
_PieceCut _cutOutPiece(cv.Mat pieceBgr) {
  final gray = cv.cvtColor(pieceBgr, cv.COLOR_BGR2GRAY);
  try {
    final blurred = cv.gaussianBlur(gray, (7, 7), 0);
    var (_, binary) = cv.threshold(blurred, 0, 255, cv.THRESH_BINARY + cv.THRESH_OTSU);

    // The background touches the photo's border; make it black.
    final border = cv.mean(binary.region(cv.Rect(0, 0, binary.cols, 8))).val1 +
        cv.mean(binary.region(cv.Rect(0, binary.rows - 8, binary.cols, 8))).val1;
    if (border / 2 > 127) {
      binary = cv.bitwiseNOT(binary);
    }

    final (contours, _) = cv.findContours(binary, cv.RETR_EXTERNAL, cv.CHAIN_APPROX_SIMPLE);
    var bestIndex = -1;
    var bestArea = 0.0;
    for (var i = 0; i < contours.length; i++) {
      final area = cv.contourArea(contours[i]);
      if (area > bestArea) {
        bestArea = area;
        bestIndex = i;
      }
    }
    final photoArea = (gray.cols * gray.rows).toDouble();
    if (bestIndex < 0 || bestArea < photoArea * 0.02 || bestArea > photoArea * 0.95) {
      return _PieceCut(gray, null);
    }

    final mask = cv.Mat.zeros(gray.rows, gray.cols, cv.MatType.CV_8UC1);
    cv.drawContours(mask, contours, bestIndex, cv.Scalar.all(255), thickness: -1);
    // Shrink the mask a little: features on the cut edge never match the picture.
    final kernel = cv.getStructuringElement(cv.MORPH_ELLIPSE, (9, 9));
    final eroded = cv.erode(mask, kernel);

    final box = cv.boundingRect(contours[bestIndex]);
    return _PieceCut(gray.region(box).clone(), eroded.region(box).clone());
  } catch (_) {
    return _PieceCut(gray, null);
  }
}
