import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/widgets/namaa_plant.dart';
import 'package:namaa/core/sign_in/create_account_page.dart';
import 'package:namaa/core/sign_in/potted_plant.dart';
import 'package:namaa/l10n/namaa_strings_ar.dart';

import '../../support/namaa_host.dart';
import '../../support/real_fonts.dart';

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

  group('the page to make an account', () {
    setUpAll(loadRealFonts);
    final ar = NamaaStringsAr();

    // From the `layout.json` of the approved design.
    for (final (platform, size, box, title) in const [
      (mobile, Size(390, 844), Rect.fromLTWH(113, 56, 164, 164), 220.0),
      (mobile, Size(360, 640), Rect.fromLTWH(156, 12, 48, 48), 72.0),
      (mobile, Size(430, 932), Rect.fromLTWH(129, 56, 172, 172), 228.0),
      (desktop, Size(1280, 800), Rect.fromLTWH(106.7, 240, 320, 320), 154.0),
      (desktop, Size(1920, 936), Rect.fromLTWH(200, 268, 400, 400), 195.0),
      (desktop, Size(880, 600), Rect.fromLTWH(53.3, 170, 260, 260), 93.0),
    ]) {
      testWidgets('is where the design says at ${size.width.toInt()}', (
        tester,
      ) async {
        await pumpNamaa(
          tester,
          const CreateAccountPage(),
          platform: platform,
          size: size,
          still: true,
          center: false,
        );
        final at = tester.widget<PottedPlant>(find.byType(PottedPlant)).box;
        expect(at.left, closeTo(box.left, 0.1));
        expect(at.top, closeTo(box.top, 0.1));
        expect(at.width, box.width);
        final words = find.bySemanticsLabel(ar.accountCreateTitle);
        expect(tester.getRect(words).top, closeTo(title, 0.5));
        expect(find.text(ar.accountCreateText), findsOneWidget);
        expect(tester.hasRunningAnimations, isFalse);
      });
    }

    testWidgets('waits for the plant before its words', (tester) async {
      await pumpNamaa(
        tester,
        CreateAccountPage(plant: plant),
        platform: mobile,
        center: false,
      );
      double shows() => tester
          .widget<Opacity>(
            find.ancestor(
              of: find.text(ar.accountCreateText),
              matching: find.byType(Opacity),
            ),
          )
          .opacity;
      Future<void> wait(int ms) async {
        for (var i = 0; i < ms; i += 50) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      await wait(1300);
      expect(shows(), 0);
      await wait(1200);
      expect(shows(), 1);
    });
  });
}
