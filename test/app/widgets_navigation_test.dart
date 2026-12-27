import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_command_menu.dart';
import 'package:namaa/app/widgets/namaa_dock.dart';
import 'package:namaa/app/widgets/namaa_glass.dart';
import 'package:namaa/app/widgets/namaa_page.dart';
import 'package:namaa/app/widgets/namaa_place.dart';
import 'package:namaa/app/widgets/namaa_pressable.dart';
import 'package:namaa/app/widgets/namaa_search_field.dart';
import 'package:namaa/app/widgets/namaa_shell.dart';
import 'package:namaa/app/widgets/namaa_sidebar.dart';
import 'package:namaa/app/widgets/namaa_strike.dart';
import 'package:namaa/app/widgets/namaa_surface.dart';
import 'package:namaa/app/widgets/namaa_tabs.dart';
import 'package:namaa/app/widgets/namaa_window.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../support/namaa_host.dart';

NamaaPlace _place(int i, {int badge = 0}) => NamaaPlace(
  id: i,
  label: 'مكان $i',
  icon: PhosphorIconsLight.circle,
  activeIcon: PhosphorIconsFill.circle,
  badge: badge,
);

/// Keeps the place where the user is.
class _Shell extends StatefulWidget {
  const _Shell({
    this.onAdd,
    this.hidesDock = false,
    this.folded = false,
    this.onFolded,
    this.actions = const [],
  });

  final VoidCallback? onAdd;
  final bool hidesDock;
  final bool folded;
  final ValueChanged<bool>? onFolded;
  final List<NamaaPageAction> actions;

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  Object current = 1;

  @override
  Widget build(BuildContext context) => NamaaShell(
    groups: [
      NamaaPlaceGroup(places: [_place(1), _place(2, badge: 3), _place(3)]),
      NamaaPlaceGroup(title: 'مجموعة', places: [_place(4), _place(5)]),
    ],
    last: _place(6),
    current: current,
    hidesDock: widget.hidesDock,
    sidebarFolded: widget.folded,
    onSidebarFolded: widget.onFolded,
    onPlace: (id) => setState(() => current = id),
    adds: [
      NamaaAddAction(
        label: 'حاجة جديدة',
        icon: PhosphorIconsLight.note,
        motion: NamaaActionIcons.pencil,
        onAdd: widget.onAdd ?? () {},
      ),
    ],
    child: NamaaPage(
      title: 'صفحة $current',
      actions: widget.actions,
      child: const SizedBox(height: 3000, child: Text('بداية')),
    ),
  );
}

final _plus = find.widgetWithIcon(NamaaPressable, PhosphorIconsLight.plus);

Object _current(WidgetTester tester) =>
    tester.state<_ShellState>(find.byType(_Shell)).current;

double _scrolled(WidgetTester tester) => tester
    .state<ScrollableState>(
      find
          .descendant(
            of: find.byType(NamaaPage),
            matching: find.byType(Scrollable),
          )
          .first,
    )
    .position
    .pixels;

void main() {
  group('dock', () {
    Future<void> pump(
      WidgetTester tester, {
      VoidCallback? onAdd,
      bool hidesDock = false,
      double textScale = 1,
      String language = 'ar',
    }) => pumpNamaa(
      tester,
      _Shell(onAdd: onAdd, hidesDock: hidesDock),
      platform: mobile,
      center: false,
      textScale: textScale,
      language: language,
    );

    testWidgets('has four places at the approved height', (tester) async {
      await pump(tester);
      final bar = find.descendant(
        of: find.byType(NamaaDock),
        matching: find.text('مكان 1'),
      );
      expect(bar, findsOneWidget);
      final plus = tester.getRect(_plus);
      expect(plus.size, const Size(64, 64));
      expect(plus.bottom, 844 - 24);
      expect(plus.left, 16);
      await tester.tap(find.text('مكان 3'));
      await tester.pumpAndSettle();
      expect(_current(tester), 3);
      expect(find.text('صفحة 3'), findsWidgets);
    });

    testWidgets('leaves for a page that has its own bar', (tester) async {
      await pump(tester, hidesDock: true);
      await tester.pumpAndSettle();
      await tester.tap(find.text('مكان 3'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(_current(tester), 1);
      expect(find.bySemanticsLabel('مكان 3'), findsNothing);
    });

    testWidgets('the same place again goes to the top', (tester) async {
      await pump(tester);
      await tester.dragFrom(const Offset(200, 500), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(_scrolled(tester), greaterThan(200));
      await tester.tap(find.text('مكان 1'));
      await tester.pumpAndSettle();
      expect(_scrolled(tester), 0);
    });

    testWidgets('plus opens the panel, and a place in it closes it', (
      tester,
    ) async {
      await pump(tester);
      await tester.tap(_plus);
      await tester.pumpAndSettle();
      expect(find.text('أماكن تانية').hitTestable(), findsOneWidget);
      await tester.tap(find.text('مكان 5'));
      await tester.pumpAndSettle();
      expect(_current(tester), 5);
      expect(find.text('أماكن تانية').hitTestable(), findsNothing);
    });

    testWidgets('an add runs once, after the panel starts to close', (
      tester,
    ) async {
      var adds = 0;
      await pump(tester, onAdd: () => adds++);
      await tester.tap(_plus);
      await tester.pumpAndSettle();
      await tester.tap(find.text('حاجة جديدة'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(adds, 0);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(adds, 1);
    });

    testWidgets('closes outside, by back, and by a drag past 80', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      await pump(tester);
      final title = find.text('أماكن تانية').hitTestable();
      Future<void> open() async {
        await tester.tap(_plus);
        await tester.pumpAndSettle();
        expect(title, findsOneWidget);
      }

      await open();
      await tester.tapAt(const Offset(200, 100));
      await tester.pumpAndSettle();
      expect(title, findsNothing);

      await open();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(title, findsNothing);

      await open();
      await tester.timedDrag(
        title,
        const Offset(0, 60),
        const Duration(milliseconds: 200),
      );
      await tester.pumpAndSettle();
      expect(title, findsOneWidget);
      expect(haptics, isEmpty);
      await tester.timedDrag(
        title,
        const Offset(0, 140),
        const Duration(milliseconds: 200),
      );
      await tester.pumpAndSettle();
      expect(title, findsNothing);
      expect(haptics, ['selectionClick']);
    });

    testWidgets('double text does not overflow', (tester) async {
      await pump(tester, textScale: 2, language: 'en');
      await tester.tap(_plus);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('sidebar', () {
    Future<void> pump(WidgetTester tester, {double width = 1200}) => pumpNamaa(
      tester,
      const _Shell(),
      platform: desktop,
      center: false,
      size: Size(width, 700),
    );

    double width(WidgetTester tester) =>
        tester.getSize(find.byType(NamaaSidebar)).width - 16;

    testWidgets('is 232 wide on the right in Arabic', (tester) async {
      await pump(tester);
      expect(width(tester), 232);
      expect(tester.getRect(find.byType(NamaaSidebar)).right, 1200);
      await tester.tap(find.text('مكان 4'));
      await tester.pumpAndSettle();
      expect(_current(tester), 4);
    });

    testWidgets('folds in a narrow window, and Ctrl B opens it', (
      tester,
    ) async {
      await pump(tester, width: 1000);
      expect(width(tester), 64);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(width(tester), 232);
      expect(tester.takeException(), isNull);
    });

    testWidgets('its button folds it once', (tester) async {
      await pump(tester);
      await tester.tap(find.bySemanticsLabel('اقفل الشريط'));
      await tester.pumpAndSettle();
      expect(width(tester), 64);
    });

    group('remembers', () {
      final heard = <bool>[];

      Future<void> open(
        WidgetTester tester, {
        required bool folded,
        double width = 1200,
      }) {
        heard.clear();
        return pumpNamaa(
          tester,
          _Shell(folded: folded, onFolded: heard.add),
          platform: desktop,
          center: false,
          size: Size(width, 700),
        );
      }

      Future<void> press(WidgetTester tester) async {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
      }

      Future<void> resize(WidgetTester tester, double width) async {
        tester.view.physicalSize = Size(width, 700);
        await tester.pumpAndSettle();
      }

      testWidgets('starts as it was left and tells of a new choice', (
        tester,
      ) async {
        await open(tester, folded: true);
        expect(width(tester), 64);
        await press(tester);
        expect(width(tester), 232);
        await press(tester);
        expect(heard, [false, true]);
      });

      testWidgets('a narrow window does not change the choice', (tester) async {
        await open(tester, folded: false);
        await resize(tester, 1000);
        expect(width(tester), 64);
        await press(tester);
        expect(width(tester), 232);
        await press(tester);
        await resize(tester, 1200);
        expect(width(tester), 232);
        expect(heard, isEmpty);
      });

      testWidgets('a folded bar stays folded when the window grows', (
        tester,
      ) async {
        await open(tester, folded: true, width: 1000);
        await press(tester);
        expect(width(tester), 232);
        await resize(tester, 1200);
        expect(width(tester), 64);
      });

      testWidgets('a choice that comes from outside is followed', (
        tester,
      ) async {
        await open(tester, folded: false);
        await open(tester, folded: true);
        await tester.pumpAndSettle();
        expect(width(tester), 64);
      });
    });

    testWidgets('arrows move between places', (tester) async {
      await pump(tester);
      await tester.tap(find.text('مكان 2'));
      await tester.pumpAndSettle();
      for (var i = 0; i < 20; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final label = tester.binding.focusManager.primaryFocus?.context
            ?.findAncestorWidgetOfExactType<NamaaSidebar>();
        if (label != null && i >= 2) break;
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(_current(tester), 3);
    });
  });

  group('page', () {
    Widget page({VoidCallback? onBack}) => NamaaPage(
      title: 'عنوان الصفحة',
      onBack: onBack,
      actions: [
        NamaaPageAction(
          icon: PhosphorIconsLight.star,
          label: 'نجمة',
          onPressed: () {},
        ),
      ],
      commands: [NamaaCommand(label: 'مشاركة', onRun: () {})],
      child: const SizedBox(height: 3000, child: Text('بداية')),
    );

    testWidgets('mobile puts every action behind the dots', (tester) async {
      var backs = 0;
      await pumpNamaa(
        tester,
        page(onBack: () => backs++),
        platform: mobile,
        center: false,
      );
      expect(find.bySemanticsLabel('نجمة'), findsNothing);
      await tester.tap(find.bySemanticsLabel('أوامر'));
      await tester.pumpAndSettle();
      expect(find.text('نجمة'), findsOneWidget);
      expect(find.text('مشاركة'), findsOneWidget);
      await tester.tapAt(const Offset(200, 700));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('رجوع'));
      await tester.pumpAndSettle();
      expect(backs, 1);
    });

    testWidgets('desktop shows the action beside the dots', (tester) async {
      await pumpNamaa(tester, page(), platform: desktop, center: false);
      expect(find.bySemanticsLabel('نجمة'), findsOneWidget);
      expect(find.bySemanticsLabel('أوامر'), findsOneWidget);
      expect(find.byType(NamaaWindowButtons), findsNothing);
    });

    testWidgets('the desktop search turns to glass with the bar', (
      tester,
    ) async {
      await pumpNamaa(
        tester,
        NamaaPage(
          title: 'صفحة',
          search: NamaaSearchField(hint: 'دوّر', onChanged: (_) {}),
          child: const SizedBox(height: 3000),
        ),
        platform: desktop,
        center: false,
      );
      Finder inSearch(Type type) => find.descendant(
        of: find.byType(NamaaSearchField),
        matching: find.byType(type),
      );
      double fill() =>
          tester.widget<NamaaSurface>(inSearch(NamaaSurface).first).color!.a;
      double glass() =>
          tester.widget<NamaaGlass>(inSearch(NamaaGlass)).reveal.value;
      expect((fill(), glass()), (1, 0));
      await tester.drag(find.byType(NamaaPage), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect((fill(), glass()), (0, 1));
      await tester.drag(find.byType(NamaaPage), const Offset(0, 600));
      await tester.pumpAndSettle();
      expect((fill(), glass()), (1, 0));
    });

    testWidgets('mobile floats a bar over the end of the page', (tester) async {
      await pumpNamaa(
        tester,
        const NamaaPage(title: 'صفحة', bar: Text('زرار'), child: Text('كلام')),
        platform: mobile,
        center: false,
      );
      expect(tester.getRect(find.text('زرار')).bottom, greaterThan(760));
      expect(find.byType(NamaaGlass), findsWidgets);
    });

    testWidgets('desktop puts the side card beside, or above when narrow', (
      tester,
    ) async {
      for (final (width, beside) in [(1200.0, true), (900.0, false)]) {
        await pumpNamaa(
          tester,
          const NamaaPage(
            title: 'صفحة',
            aside: SizedBox(key: ValueKey('card'), height: 300),
            child: Text('كلام'),
          ),
          platform: desktop,
          size: Size(width, 800),
          center: false,
        );
        await tester.pumpAndSettle();
        final card = tester.getRect(find.byKey(const ValueKey('card')));
        final words = tester.getRect(find.text('كلام'));
        if (beside) {
          expect(card.width, NamaaDesktop.aside);
          expect(card.right, lessThan(words.left));
        } else {
          expect(card.bottom, lessThan(words.top));
        }
      }
    });

    testWidgets('a line crosses the title of a finished thing', (tester) async {
      await pumpNamaa(
        tester,
        const NamaaPage(title: 'مهمة', done: true, child: Text('كلام')),
        platform: mobile,
        center: false,
      );
      expect(tester.widget<NamaaStrike>(find.byType(NamaaStrike)).done, isTrue);
    });

    testWidgets('the mobile title leaves with the page', (tester) async {
      await pumpNamaa(tester, page(), platform: mobile, center: false);
      final title = find.text('عنوان الصفحة');
      final before = tester.getTopLeft(title).dy;
      await tester.dragFrom(const Offset(200, 500), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(title).dy, lessThan(before - 100));
      // Nothing takes its place in the bar.
      expect(title, findsOneWidget);
      expect(
        find.ancestor(of: title, matching: find.byType(NamaaGlass)),
        findsNothing,
      );
    });
  });

  group('tabs', () {
    late int selected;

    Widget tabs(int count, {int start = 0, Set<int> off = const {}}) {
      selected = start;
      return StatefulBuilder(
        builder: (context, setState) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            NamaaTabs(
              tabs: [
                for (var i = 0; i < count; i++)
                  NamaaTab(
                    'تبويب $i',
                    count: i == 1 ? 4 : 0,
                    enabled: !off.contains(i),
                  ),
              ],
              selected: selected,
              onChanged: (i) => setState(() => selected = i),
            ),
            NamaaTabContent(selected: selected, child: Text('محتوى $selected')),
            NamaaButton(label: 'زرار', onPressed: () {}),
          ],
        ),
      );
    }

    for (final (platform, height) in [(mobile, 56.0), (desktop, 40.0)]) {
      testWidgets('height on ${platform.name}', (tester) async {
        await pumpNamaa(tester, tabs(2), platform: platform);
        expect(tester.getSize(find.byType(NamaaTabs)).height, height);
        await tester.tap(find.text('تبويب 1'));
        await tester.pumpAndSettle();
        expect(selected, 1);
        expect(find.text('محتوى 1'), findsOneWidget);
      });
    }

    testWidgets('a disabled tab ignores presses and arrows pass it', (
      tester,
    ) async {
      await pumpNamaa(tester, tabs(4, off: {1}), platform: desktop);
      await tester.tap(find.text('تبويب 1'), warnIfMissed: false);
      expect(selected, 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      // Arabic goes to the left.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(selected, 2);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pumpAndSettle();
      expect(selected, 3);
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pumpAndSettle();
      expect(selected, 0);
    });

    testWidgets('a chosen tab outside comes into view', (tester) async {
      await pumpNamaa(tester, tabs(9, start: 8), platform: mobile);
      await tester.pumpAndSettle();
      final box = tester.getRect(find.text('تبويب 8'));
      expect(box.left, greaterThan(0));
      expect(box.right, lessThan(390));
    });

    testWidgets('the wheel and the arrow move the desktop tabs', (
      tester,
    ) async {
      await pumpNamaa(
        tester,
        SizedBox(width: 400, child: tabs(9)),
        platform: desktop,
      );
      await tester.pumpAndSettle();
      final before = tester.getTopLeft(find.text('تبويب 2')).dx;
      await tester.sendEventToBinding(
        PointerScrollEvent(
          position: tester.getCenter(find.byType(NamaaTabs)),
          scrollDelta: const Offset(0, 60),
        ),
      );
      await tester.pumpAndSettle();
      final wheeled = tester.getTopLeft(find.text('تبويب 2')).dx;
      expect(wheeled, before + 60);
      await tester.tap(find.bySemanticsLabel('التبويبات اللي بعد'));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('تبويب 2')).dx, greaterThan(wheeled));
    });
  });

  group('window', () {
    late List<String> calls;

    setUp(() {
      calls = [];
      NamaaWindow.framed = true;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('window_manager'), (
            call,
          ) async {
            calls.add(call.method);
            return call.method.startsWith('is') ? false : null;
          });
    });
    tearDown(() {
      NamaaWindow.framed = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('window_manager'),
            null,
          );
    });

    testWidgets('the three buttons do their work', (tester) async {
      await pumpNamaa(tester, const _Shell(), platform: desktop, center: false);
      for (final label in ['صغّر', 'كبّر', 'اقفل']) {
        await tester.tap(find.bySemanticsLabel(label));
        await tester.pumpAndSettle();
      }
      expect(calls, containsAllInOrder(['minimize', 'maximize', 'close']));
    });

    testWidgets('the bar drags the window', (tester) async {
      await pumpNamaa(tester, const _Shell(), platform: desktop, center: false);
      await tester.dragFrom(const Offset(500, 28), const Offset(60, 20));
      await tester.pumpAndSettle();
      expect(calls, contains('startDragging'));
    });

    testWidgets('a Mac keeps its own buttons', (tester) async {
      await pumpNamaa(
        tester,
        const _Shell(),
        platform: TargetPlatform.macOS,
        center: false,
      );
      expect(find.byType(NamaaWindowButtons), findsNothing);
      expect(find.text('نماء'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    for (final language in ['ar', 'en']) {
      testWidgets('nothing stands under the buttons of a Mac, $language', (
        tester,
      ) async {
        for (final width in [900.0, 1400.0]) {
          await pumpNamaa(
            tester,
            _Shell(
              actions: [
                NamaaPageAction(
                  icon: PhosphorIconsLight.shareNetwork,
                  label: 'شارك',
                  onPressed: () {},
                ),
              ],
            ),
            platform: TargetPlatform.macOS,
            language: language,
            size: Size(width, 700),
            center: false,
          );
          await tester.pumpAndSettle();
          const buttons = Rect.fromLTWH(0, 0, 68, 28);
          for (final element in find.byType(NamaaPressable).evaluate()) {
            final box = element.renderObject! as RenderBox;
            final place = box.localToGlobal(Offset.zero) & box.size;
            expect(place.overlaps(buttons), isFalse, reason: '$width $place');
          }
        }
      });
    }
  });
}
