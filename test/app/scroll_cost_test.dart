import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/widgets/namaa_glass.dart';
import 'package:namaa/app/widgets/namaa_page.dart';
import 'package:namaa/app/widgets/namaa_place.dart';
import 'package:namaa/app/widgets/namaa_row.dart';
import 'package:namaa/app/widgets/namaa_sheet.dart';
import 'package:namaa/app/widgets/namaa_shell.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../support/namaa_host.dart';
import '../support/scroll_cost.dart';

/// A long page with everything that floats above a page.
class _Long extends StatelessWidget {
  const _Long({this.bar = false, this.solid = false});

  final bool bar;
  final bool solid;

  @override
  Widget build(BuildContext context) => NamaaEffects(
    solidGlass: solid,
    child: NamaaShell(
      groups: const [
        NamaaPlaceGroup(
          places: [
            NamaaPlace(
              id: 1,
              label: 'Today',
              icon: PhosphorIconsLight.house,
              activeIcon: PhosphorIconsFill.house,
            ),
          ],
        ),
      ],
      current: 1,
      onPlace: (_) {},
      hidesDock: bar,
      child: NamaaPage(
        title: 'Page',
        onBack: () {},
        actions: [
          NamaaPageAction(
            icon: PhosphorIconsLight.plus,
            label: 'Add',
            onPressed: () {},
          ),
        ],
        bar: bar ? const SizedBox(height: 48) : null,
        child: Column(children: [for (var i = 0; i < 40; i++) _row(i)]),
      ),
    ),
  );

  static Widget _row(int i) =>
      NamaaRow(title: 'Row $i', toggled: false, onToggled: (_) {});
}

/// The words of a row have a layer of their own in any case, so look at this.
RenderObject _face(WidgetTester tester, String title) => tester.renderObject(
  find
      .descendant(
        of: find.widgetWithText(NamaaRow, title),
        matching: find.byType(MouseRegion),
      )
      .first,
);

/// A page over a list that can have any length.
Widget _list({int count = 1000, Widget? aside}) => NamaaPage(
  title: 'Page',
  aside: aside,
  lists: [
    NamaaRowGroup.long(
      title: 'Group',
      count: count,
      builder: (context, i) => _Long._row(i),
    ),
  ],
  child: const Text('Before'),
);

void main() {
  for (final platform in [mobile, desktop]) {
    testWidgets('a long list builds what is near on ${platform.name}', (
      tester,
    ) async {
      await pumpNamaa(tester, _list(), platform: platform, center: false);
      await tester.pumpAndSettle();
      expect(tester.widgetList(find.byType(NamaaRow)).length, lessThan(30));
      // Only rows that come near are drawn. The others just move.
      final row = _face(tester, 'Row 5');
      final finger = await tester.startGesture(
        tester.getCenter(find.byType(NamaaPage)),
      );
      await finger.moveBy(const Offset(0, -40));
      await tester.pumpAndSettle();
      final drawn = await paintedIn(() async {
        for (var i = 0; i < 20; i++) {
          await finger.moveBy(const Offset(0, -8));
          await tester.pump(const Duration(milliseconds: 16));
        }
      });
      expect(drawn, isNotEmpty);
      expect(drawn, isNot(contains(row)));
      await finger.up();
      await tester.pumpAndSettle();
    });

    testWidgets('a long list looks like a short one on ${platform.name}', (
      tester,
    ) async {
      Future<List<Rect>> places({required bool long}) async {
        await pumpNamaa(
          tester,
          long
              ? _list(count: 4, aside: const Text('Aside'))
              : NamaaPage(
                  title: 'Page',
                  aside: const Text('Aside'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Before'),
                      NamaaRowGroup(
                        title: 'Group',
                        children: [for (var i = 0; i < 4; i++) _Long._row(i)],
                      ),
                    ],
                  ),
                ),
          platform: platform,
          center: false,
        );
        await tester.pumpAndSettle();
        return [
          tester.getRect(find.text('Group')),
          for (var i = 0; i < 4; i++)
            tester.getRect(find.widgetWithText(NamaaRow, 'Row $i')),
        ];
      }

      final short = await places(long: false);
      await tester.pumpWidget(const SizedBox());
      expect(await places(long: true), short);
    });

    for (final bar in [if (platform == mobile) true, false]) {
      testWidgets('a scroll is light on ${platform.name}, bar: $bar', (
        tester,
      ) async {
        await pumpNamaa(
          tester,
          _Long(bar: bar),
          platform: platform,
          center: false,
        );
        await tester.pumpAndSettle();
        final cost = await scrollCost(tester, find.byType(NamaaPage));
        expect(cost.copies, inInclusiveRange(1, mostScreenCopies));
        expect(cost.painted, lessThan(mostPainted));
      });
    }

    testWidgets('solid glass blurs nothing on ${platform.name}', (
      tester,
    ) async {
      await pumpNamaa(
        tester,
        const _Long(solid: true),
        platform: platform,
        center: false,
      );
      await tester.pumpAndSettle();
      final cost = await scrollCost(tester, find.byType(NamaaPage));
      expect(cost.copies, 0);
    });
  }

  testWidgets('the bar turns to glass while the finger still moves', (
    tester,
  ) async {
    await pumpNamaa(tester, const _Long(), platform: mobile, center: false);
    await tester.pumpAndSettle();
    final finger = await tester.startGesture(const Offset(200, 600));
    // Longer than the motion, with a move in every frame.
    for (var i = 0; i < 40; i++) {
      await finger.moveBy(const Offset(0, -4));
      await tester.pump(const Duration(milliseconds: 8));
    }
    final glass = tester.widgetList<NamaaGlass>(
      find.descendant(
        of: find.byType(NamaaPage),
        matching: find.byType(NamaaGlass),
      ),
    );
    expect(glass, isNotEmpty);
    expect(glass.map((g) => g.reveal.value), everyElement(1));
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('a row that moves does not draw the others', (tester) async {
    await pumpNamaa(tester, const _Long(), platform: mobile, center: false);
    await tester.pumpAndSettle();
    final press = await tester.startGesture(
      tester.getCenter(find.text('Row 3')),
    );
    await tester.pump(const Duration(milliseconds: 200));
    final drawn = await paintedIn(
      () => tester.pump(const Duration(milliseconds: 16)),
    );
    final other = _face(tester, 'Row 5');
    expect(drawn, isNotEmpty);
    expect(drawn, isNot(contains(other)));
    await press.up();
    await tester.pumpAndSettle();
  });

  testWidgets('a sheet scrolls without drawing its content', (tester) async {
    await pumpNamaa(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showNamaaSheet<void>(
            context,
            title: 'Sheet',
            builder: (_) =>
                Column(children: [for (var i = 0; i < 40; i++) _Long._row(i)]),
          ),
          child: const Text('open'),
        ),
      ),
      platform: mobile,
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final list = find.ancestor(
      of: find.text('Row 1'),
      matching: find.byType(SingleChildScrollView),
    );
    final cost = await scrollCost(tester, list);
    expect(cost.copies, 1);
    expect(cost.painted, lessThan(mostPainted));
  });

  testWidgets('pieces share what is behind them only when asked', (
    tester,
  ) async {
    await pumpNamaa(
      tester,
      BackdropGroup(
        child: Column(
          children: [
            for (final shared in [true, true, false])
              NamaaGlass(
                radius: 8,
                shared: shared,
                child: const SizedBox.square(dimension: 40),
              ),
          ],
        ),
      ),
      platform: mobile,
    );
    final keys = [
      for (final filter in tester.renderObjectList<RenderBackdropFilter>(
        find.byType(BackdropFilter),
      ))
        filter.backdropKey,
    ];
    expect(keys[0], isNotNull);
    expect(keys[1], keys[0]);
    expect(keys[2], isNull);
  });
}
