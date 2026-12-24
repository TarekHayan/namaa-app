import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

void main() {
  testWidgets('in Arabic only directional icons are mirrored', (tester) async {
    for (final directional in [false, true]) {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.rtl,
          child: Center(
            child: NamaaIcon(
              PhosphorIconsLight.checkCircle,
              directional: directional,
            ),
          ),
        ),
      );
      expect(
        find.descendant(
          of: find.byType(NamaaIcon),
          matching: find.byType(Transform),
        ),
        directional ? findsOneWidget : findsNothing,
      );
    }
  });
}
