import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_puzzle_solver/core/locator_math.dart';

void main() {
  group('inferGrid', () {
    test('6-piece toddler puzzle, landscape', () {
      final g = inferGrid(6, 4 / 3);
      expect(g.cols, 3);
      expect(g.rows, 2);
    });

    test('500 pieces at 4:3', () {
      final g = inferGrid(500, 4 / 3);
      expect(g.count, 500);
      expect(g.cols, greaterThan(g.rows));
    });

    test('1000 pieces at 1.4:1 lands within 1% of the count', () {
      final g = inferGrid(1000, 1.4);
      expect((g.count - 1000).abs(), lessThanOrEqualTo(10));
      expect(g.cols / g.rows, closeTo(1.4, 0.15));
    });

    test('portrait image puts more rows than columns', () {
      final g = inferGrid(500, 3 / 4);
      expect(g.rows, greaterThan(g.cols));
    });

    test('rejects bad input', () {
      expect(() => inferGrid(0, 1), throwsArgumentError);
      expect(() => inferGrid(10, 0), throwsArgumentError);
    });
  });

  group('quarterTurn', () {
    test('rounds to the nearest quarter', () {
      expect(quarterTurn(0), 0);
      expect(quarterTurn(44), 0);
      expect(quarterTurn(46), 90);
      expect(quarterTurn(-80), 270);
      expect(quarterTurn(181), 180);
      expect(quarterTurn(359), 0);
    });
  });

  group('rankCandidates', () {
    const grid = GridSize(2, 3); // 300 × 200 image, cells 100 × 100

    List<MatchPoint> cluster(double x, double y, int n, double angle) =>
        List.generate(n, (i) => MatchPoint(x + (i % 5) * 3, y + (i ~/ 5) * 3, angle));

    test('finds the dense cluster and its rotation', () {
      final points = [
        ...cluster(220, 140, 20, 92),
        const MatchPoint(30, 30, 0),
        const MatchPoint(150, 20, 180),
      ];
      final c = rankCandidates(points, width: 300, height: 200, grid: grid);
      expect(c, isNotEmpty);
      expect(c.first.row, 1);
      expect(c.first.col, 2);
      expect(c.first.rotationCcw, 90);
      expect(c.first.score, 20);
      expect(isConfident(c), isTrue);
    });

    test('snapped box matches the grid cell', () {
      final c = rankCandidates(cluster(120, 40, 10, 0), width: 300, height: 200, grid: grid);
      expect(c.first.boxLeft, closeTo(100 / 300, 1e-9));
      expect(c.first.boxTop, 0);
      expect(c.first.boxWidth, closeTo(100 / 300, 1e-9));
    });

    test('two similar clusters are not confident', () {
      final points = [...cluster(40, 40, 10, 0), ...cluster(240, 140, 9, 0)];
      final c = rankCandidates(points, width: 300, height: 200, grid: grid);
      expect(c.length, 2);
      expect(isConfident(c), isFalse);
    });

    test('too few matches gives no candidates', () {
      final c = rankCandidates(cluster(40, 40, 3, 0), width: 300, height: 200, grid: grid);
      expect(c, isEmpty);
    });
  });
}
