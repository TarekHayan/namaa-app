import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/widgets/namaa_spread.dart';

void main() {
  testWidgets('shows a page from a point until it is whole', (tester) async {
    var taps = 0;
    Widget at(double shown) => Directionality(
      textDirection: TextDirection.rtl,
      child: NamaaSpread(
        from: const Offset(100, 500),
        shown: AlwaysStoppedAnimation(shown),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => taps++,
        ),
      ),
    );
    await tester.pumpWidget(at(0.2));
    await tester.tapAt(const Offset(100, 480));
    expect(taps, 1);
    await tester.tapAt(const Offset(700, 50));
    expect(taps, 1);

    await tester.pumpWidget(at(1));
    await tester.tapAt(const Offset(799, 1));
    expect(taps, 2);
  });
}
