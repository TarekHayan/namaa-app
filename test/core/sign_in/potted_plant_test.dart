import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/widgets/namaa_plant.dart';
import 'package:namaa/core/sign_in/potted_plant.dart';

void main() {
  final plant = NamaaPlantOnItsWay(
    box: const Rect.fromLTWH(95, 250, 200, 200),
    scale: 1,
    sway: NamaaPlantSway()..push(100, 200, -200),
    ringAt: const Offset(195, 350),
    ringSince: 240,
  );

  group('on its way from Welcome', () {
    late int touches;
    late PottedPlantMotion motion;
    void until(double ms) {
      while (motion.now < ms) {
        motion.step(1 / 120);
      }
    }

    setUp(() {
      touches = 0;
      motion = PottedPlantMotion(from: plant, onTouch: () => touches++)
        ..growth = 0.26;
    });

    test('the plant becomes a seed, which hops into the pot', () {
      expect(motion.shrunk.seed, 0);
      until(500);
      expect(motion.shrunk.seed, inExclusiveRange(0, 1));
      expect(motion.hop, isNull);
      expect(motion.seed, 0);
      expect(motion.potBelow, 1);
      expect(touches, 0);

      until(PlantArrival.hops + 1);
      expect(motion.shrunk.seed, 1);
      expect(motion.shrunk.lean, 0);
      expect(motion.shrinking, isFalse);
      expect(motion.hop, closeTo(0, 0.02));
      expect(touches, 1);

      until(PlantArrival.pot + PlantArrival.potLasts);
      expect(motion.potBelow, 0);
      expect(motion.squash, const Size(1, 1));

      until(PlantArrival.lands + 1);
      expect(motion.hop, isNull);
      expect(touches, 2);
      until(PlantArrival.lands + 80);
      expect(motion.squash.height, lessThan(1));
      expect(motion.size, 0);
      expect(motion.seed, 1);

      until(PlantArrival.grows + 1500);
      expect(motion.squash, const Size(1, 1));
      expect(motion.size, closeTo(0.27 + 0.73 * 0.26, 0.02));
      expect(motion.seed, 0);
      expect(touches, 2);
    });

    test('a stop of the device leaves it whole', () {
      motion.step(5);
      expect(motion.pose.lean.abs(), lessThan(16));
      expect(motion.size, inInclusiveRange(0, 1.1));
    });
  });

  group('in the pot', () {
    late PottedPlantMotion motion;
    void until(double ms) {
      while (motion.now < ms) {
        motion.step(1 / 120);
      }
    }

    setUp(() {
      motion = PottedPlantMotion(onTouch: () {})..growth = 0.5;
      until(PlantArrival.grows + 4000);
    });

    double leanAfter(void Function() does) {
      final before = motion.pose.lean;
      does();
      until(motion.now + 120);
      return motion.pose.lean - before;
    }

    test('a push leans it to the side that is asked for', () {
      expect(leanAfter(() => motion.push(1, 1)), greaterThan(3));
      until(motion.now + 4000);
      expect(leanAfter(() => motion.push(1, -1)), lessThan(-3));
    });

    test('a letter that is not seen stirs it', () {
      final big = motion.pose.big;
      motion.stir();
      until(motion.now + 80);
      expect(motion.pose.big, greaterThan(big + 1));
    });

    test('it leans to what draws it', () {
      motion.wants = 9;
      until(motion.now + 4000);
      expect(motion.pose.lean, closeTo(9, 1.5));
    });

    test('when it becomes whole it is pushed, and a ring opens', () {
      expect(motion.ring, isNull);
      final lean = leanAfter(() => motion.growth = 1);
      expect(lean, greaterThan(2));
      expect(motion.ring, lessThan(0));
      until(motion.now + 260);
      expect(motion.ring, inExclusiveRange(0, 1));
    });

    test('one that is whole from the start has no ring', () {
      final whole = PottedPlantMotion(onTouch: () {})..growth = 1;
      expect(whole.ring, isNull);
    });

    test('asleep it hangs, and breathes', () {
      final awake = motion.pose;
      motion.sleep = 1;
      until(motion.now + 4000);
      expect(motion.pose.small, greaterThan(awake.small + 45));
      expect(motion.pose.big, lessThan(awake.big - 25));
      expect(motion.pose.lean, closeTo(12, 1.5));
      final small = motion.pose.small;
      until(motion.now + 900);
      expect(motion.pose.small, isNot(closeTo(small, 0.5)));
    });

    test('one that begins asleep does not fall asleep', () {
      final asleep = PottedPlantMotion(onTouch: () {})
        ..sleep = 1
        ..growth = 1;
      asleep.step(1 / 120);
      expect(asleep.pose.lean, closeTo(12, 0.5));
    });

    test('thirsty it droops, and stands again with water', () {
      final well = motion.pose;
      motion.thirst = 1;
      until(motion.now + 4000);
      expect(motion.pose.small, closeTo(well.small - 30, 6));
      expect(motion.pose.big, closeTo(well.big + 40, 6));
      expect(motion.pose.lean, closeTo(well.lean + 5, 2.5));
      motion.thirst = 0;
      until(motion.now + 4000);
      expect(motion.pose.big, closeTo(well.big, 6));
    });

    test('a drop on its way keeps it thirsty until it lands', () {
      motion.thirst = 0.72;
      until(motion.now + 4000);
      final thirsty = motion.pose.big;
      motion
        ..drop(Offset.zero)
        ..thirst = 0.42;
      final left = motion.now;
      until(left + PlantDrop.lands - 40);
      expect(motion.pose.big, closeTo(thirsty, 4));
      until(left + 4000);
      expect(motion.pose.big, closeTo(thirsty - 12, 5));
    });

    test('with less motion it takes its pose at once', () {
      final well = (motion..still = true)..stand();
      final big = well.pose.big;
      motion
        ..thirst = 0.42
        ..stand();
      expect(motion.pose.big, closeTo(big + 16.8, 0.1));
    });

    test('one that is not celebrated gets no ring', () {
      motion
        ..rings = false
        ..growth = 1;
      expect(motion.ring, isNull);
      motion.bloom();
      expect(motion.ring, lessThan(0));
    });

    test('with less motion nothing pushes it', () {
      motion
        ..still = true
        ..growth = 1
        ..stand()
        ..push(1, 1)
        ..stir();
      expect(motion.ring, isNull);
      expect(motion.pose.lean, 0);
      expect(motion.size, 1);
    });
  });
}
