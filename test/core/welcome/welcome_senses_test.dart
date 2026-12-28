import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/core/welcome/logic/welcome_senses.dart';

void main() {
  group('shaking', () {
    late WelcomeShakes shakes;
    setUp(() => shakes = WelcomeShakes());
    ({bool peak, bool shake}) at(int ms, [double strength = 15]) =>
        shakes.feel(strength, Duration(milliseconds: ms));

    test('three peaks in a short time are a shake', () {
      expect(at(0), (peak: true, shake: false));
      expect(at(200), (peak: true, shake: false));
      expect(at(400), (peak: true, shake: true));
    });

    test('a walk is not a shake', () {
      for (var ms = 0; ms < 4000; ms += 200) {
        expect(at(ms, 8), (peak: false, shake: false));
      }
    });

    test('one peak is not counted twice', () {
      expect(at(0).peak, isTrue);
      expect(at(100).peak, isFalse);
      expect(at(150).peak, isTrue);
    });

    test('peaks that are far apart are not a shake', () {
      for (var ms = 0; ms < 5000; ms += 500) {
        expect(at(ms).shake, isFalse);
      }
    });

    test('a shake rests before the next one', () {
      final shaken = [
        for (var ms = 0; ms <= 2000; ms += 200)
          if (at(ms).shake) ms,
      ];
      expect(shaken, [400, 1600]);
    });
  });

  test('the phone that is held to read is at rest', () {
    expect(welcomeTilt(0, 6.94, 6.94).distance, closeTo(0, 0.001));
    // Its right side goes down.
    expect(welcomeTilt(-3, 6.5, 6.5).dx, greaterThan(0.5));
    // Upright, then flat.
    expect(welcomeTilt(0, 9.8, 0).dy, 1);
    expect(welcomeTilt(0, 0, 9.8).dy, -1);
  });
}
