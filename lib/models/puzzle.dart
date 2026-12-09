enum PuzzleMode { boxCover, solvedPuzzle }

extension PuzzleModeLabel on PuzzleMode {
  String get label => switch (this) {
        PuzzleMode.boxCover => 'Box cover',
        PuzzleMode.solvedPuzzle => 'Solved puzzle',
      };
}

/// One puzzle in the library. Its reference image lives next to the library
/// index, in a folder named after [id].
class Puzzle {
  Puzzle({
    required this.id,
    required this.name,
    required this.mode,
    required this.pieceCount,
    required this.createdAt,
  });

  /// Bumped when the stored format changes; used by import/export later.
  static const int formatVersion = 1;

  final String id;
  String name;
  final PuzzleMode mode;
  final int pieceCount;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'mode': mode.name,
        'pieceCount': pieceCount,
        'createdAt': createdAt.toIso8601String(),
        'formatVersion': formatVersion,
      };

  factory Puzzle.fromJson(Map<String, dynamic> json) => Puzzle(
        id: json['id'] as String,
        name: json['name'] as String,
        mode: PuzzleMode.values.byName(json['mode'] as String),
        pieceCount: json['pieceCount'] as int,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}
