# Jigsaw Puzzle Solver

Android app that finds where a jigsaw piece belongs. Photograph the box cover or the solved puzzle, then snap a loose piece, and the app highlights its spot and which way to turn it.

## Modes

| Mode | Reference | How a piece is located |
| --- | --- | --- |
| Box cover | One photo of the box lid, plus the piece count | Picture matching |
| Solved puzzle | Two overhead photos of the assembled puzzle, lit from two low angles | Picture matching, re-ranked by matching the piece outline against detected seams |

Both modes share one lookup flow: photograph a piece picture-side up on a plain surface, and the app shows its position, row/column and rotation. When unsure, it shows the top 3 candidates.

Other features (planned):

- Puzzle library: every added puzzle is stored on the device with its progress.
- Export and import puzzle files to share them with other users.
- Fully offline; photos never leave the device.

## Status

Milestone 1 (matching prototype) is in progress: box cover mode and piece lookup on Android.

| Milestone | Scope |
| --- | --- |
| M1 | Box cover reference + piece lookup, basic UI; tested on 5–10 piece toddler puzzles |
| M2 | Box cover mode complete: crop and grid adjustment, placed pieces, export/import; tested on 500–1000 pieces |
| M3 | Solved puzzle reference: two-direction capture, stitching, seam detection |
| M4 | Shape matching and combined ranking |
| M5 | Google Play release |

## Tech

- Flutter (Dart), Android first
- OpenCV via [`opencv_dart`](https://pub.dev/packages/opencv_dart) for on-device image matching
- Local JSON + image files for the puzzle library

## Getting started

See [docs/SETUP.md](docs/SETUP.md).
