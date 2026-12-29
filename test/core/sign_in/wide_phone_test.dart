import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/core/sign_in/potted_plant.dart';

import '../../support/real_fonts.dart';
import 'sign_in_host.dart';

/// An iPad has the design of the phone, with a form that does not stretch.
void main() {
  setUpAll(loadRealFonts);

  const iPad = Size(820, 1180);
  const middle = 410.0;

  void inTheMiddle(WidgetTester tester, String key, {bool wide = true}) {
    final at = rectOf(tester, key);
    expect(at.center.dx, closeTo(middle, 0.5), reason: key);
    if (wide) expect(at.width, 520, reason: key);
  }

  /// The words and the form are 520 wide, and a press lands on the plant.
  void check(WidgetTester tester, {List<String> fields = const []}) {
    inTheMiddle(tester, 'title');
    inTheMiddle(tester, 'sentence');
    for (final field in fields) {
      final box = boxOfField(tester, field);
      expect(box.width, 520, reason: field);
      expect(box.center.dx, middle, reason: field);
    }
    final plant = tester.widget<PottedPlant>(find.byType(PottedPlant)).box;
    expect(rectOf(tester, 'plant_box'), plant);
    expect(plant.center.dx, middle);
    expect(tester.takeException(), isNull);
  }

  testWidgets('creating an account, and its code', (tester) async {
    await pumpSignIn(tester, size: iPad);
    check(tester, fields: ['field_email', 'field_password']);
    inTheMiddle(tester, 'main_button');
    inTheMiddle(tester, 'bottom_line', wide: false);

    await makeAccount(tester);
    check(tester);
    expect(
      (rectOf(tester, 'code_box_0').left + rectOf(tester, 'code_box_5').right) /
          2,
      closeTo(middle, 0.5),
    );
  });

  testWidgets('signing in, a forgotten password and a new one', (tester) async {
    await pumpSignIn(tester, size: iPad, signedInBefore: true);
    check(tester, fields: ['field_email', 'field_password']);
    inTheMiddle(tester, 'main_button');

    await toForgot(tester);
    await pumpFor(tester, 600);
    check(tester, fields: ['field_email']);

    await tester.enterText(inputOf('field_email'), 'nour@mail.com');
    await tester.pump();
    await pressMain(tester);
    await typeCode(tester);
    await pumpFor(tester, 600);
    check(tester, fields: ['field_password']);
    inTheMiddle(tester, 'main_button');
  });

  testWidgets('a drag beside the form still scrolls', (tester) async {
    await pumpSignIn(tester, size: const Size(820, 600));
    final scroll = tester
        .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
        .controller!;
    await tester.dragFrom(const Offset(40, 400), const Offset(0, -200));
    await tester.pump();
    expect(scroll.offset, greaterThan(0));
  });
}
