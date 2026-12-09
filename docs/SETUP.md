# Setup

## Try the app without installing anything

Every push to `main` builds a debug APK on GitHub Actions.

1. Open the repository's **Actions** tab and pick the latest green "Android build" run.
2. Download the `app-debug-apk` artifact and unzip it.
3. Copy `app-debug.apk` to an Android phone (Android 7.0 or newer) and open it. Allow installing from unknown sources when asked.

## Build it yourself

1. Install [Flutter](https://docs.flutter.dev/get-started/install) (3.27 or newer) and Android Studio with an Android SDK.
2. Clone the repository:

   ```sh
   git clone https://github.com/malcolmcarvalho/jigsaw-puzzle-solver.git
   cd jigsaw-puzzle-solver
   ```

3. Generate the Android project files (only needed once; existing files are kept):

   ```sh
   flutter create --platforms=android --org com.malcolmcarvalho --project-name jigsaw_puzzle_solver .
   ```

4. In `android/app/build.gradle.kts` (or `build.gradle`), set `minSdk = 24`. OpenCV needs Android 7.0 or newer.
5. Commit the new `android/` folder so the project builds the same way everywhere.
6. Connect a phone with USB debugging on, then:

   ```sh
   flutter pub get
   flutter test
   flutter run
   ```

## Testing milestone 1

Start with a 5–10 piece toddler puzzle:

1. **Add puzzle** → name it, enter the piece count, photograph the box cover from straight above.
2. Open the puzzle → **Photograph piece**, with the piece picture side up on a plain table or sheet of paper that contrasts with it.
3. The result screen highlights where the piece goes and how to turn it. Small text at the bottom shows how many feature matches were found, which helps when tuning.

For toddler puzzles the app highlights an area instead of a row and column, because their pieces don't sit on a regular grid.

## Project layout

| Path | Contents |
| --- | --- |
| `lib/core/locator_math.dart` | Pure-Dart grid inference, match clustering, rotation (unit-tested) |
| `lib/vision/piece_locator.dart` | OpenCV pipeline: piece cut-out, ORB features, matching |
| `lib/services/puzzle_store.dart` | Puzzle library on the device |
| `lib/screens/` | Library, add puzzle, puzzle, result screens |
| `test/` | Unit tests |
