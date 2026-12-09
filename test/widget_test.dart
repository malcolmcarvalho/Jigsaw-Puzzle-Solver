// Also occupies the file `flutter create` would otherwise generate here.
import 'package:flutter_test/flutter_test.dart';
import 'package:jigsaw_puzzle_solver/core/locator_math.dart';

void main() {
  test('rotation labels', () {
    expect(rotationLabel(0), 'Already the right way round');
    expect(rotationLabel(90), 'Turn it 90° anticlockwise');
    expect(rotationLabel(180), 'Turn it upside down (180°)');
    expect(rotationLabel(270), 'Turn it 90° clockwise');
    expect(() => rotationLabel(45), throwsArgumentError);
  });
}
