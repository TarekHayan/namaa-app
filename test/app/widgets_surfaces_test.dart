import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_card.dart';
import 'package:namaa/app/widgets/namaa_empty_state.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_progress.dart';
import 'package:namaa/app/widgets/namaa_row.dart';
import 'package:namaa/app/widgets/namaa_surface.dart';
import 'package:namaa/app/widgets/namaa_tag.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../support/namaa_host.dart';

const _icon = NamaaIcon(PhosphorIconsLight.star);

Future<TestGesture> _mouse(WidgetTester tester, Finder over) async {
  final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await mouse.addPointer(location: Offset.zero);
  addTearDown(mouse.removePointer);
  await mouse.moveTo(tester.getCenter(over));
  await tester.pumpAndSettle();
  return mouse;
}

void main() {
  group('card', () {
    for (final (platform, height) in [(mobile, 104.0), (desktop, 120.0)]) {
      testWidgets('has the approved height on ${platform.name}', (
        tester,
      ) async {
        var taps = 0;
        await pumpNamaa(
          tester,
          NamaaCard(title: 'عنوان', description: 'وصف', onTap: () => taps++),
          platform: platform,
        );
        expect(tester.getSize(find.byType(NamaaCard)).height, height);
        await tester.tap(find.byType(NamaaCard));
        await tester.pumpAndSettle();
        expect(taps, 1);
      });
    }

    testWidgets('a chosen card turns black', (tester) async {
      await pumpNamaa(
        tester,
        NamaaCard(title: 'عنوان', selected: true, onTap: () {}),
        platform: mobile,
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<NamaaSurface>(find.byType(NamaaSurface).first).color,
        NamaaColors.light.text,
      );
    });

    testWidgets('a problem takes the place of the description', (tester) async {
      await pumpNamaa(
        tester,
        const NamaaCard(title: 'عنوان', description: 'وصف', error: 'جرّب تاني'),
        platform: desktop,
      );
      expect(find.text('وصف'), findsNothing);
      expect(find.text('جرّب تاني'), findsOneWidget);
    });

    testWidgets('a disabled or loading card ignores presses', (tester) async {
      var taps = 0;
      await pumpNamaa(
        tester,
        NamaaCards(
          children: [
            NamaaCard(title: 'مقفول', enabled: false, onTap: () => taps++),
            NamaaCard(title: 'مستني', loading: true, onTap: () => taps++),
          ],
        ),
        platform: mobile,
      );
      await tester.tap(find.text('مقفول'), warnIfMissed: false);
      await tester.tap(find.text('بيحمّل'), warnIfMissed: false);
      expect(taps, 0);
    });

    testWidgets('a short wait shows no loader', (tester) async {
      await pumpNamaa(
        tester,
        const NamaaCard(title: 'مستني', loading: true),
        platform: mobile,
      );
      double shown() => tester
          .widget<FadeTransition>(
            find
                .ancestor(
                  of: find.text('بيحمّل'),
                  matching: find.byType(FadeTransition),
                )
                .first,
          )
          .opacity
          .value;
      final height = tester.getSize(find.byType(NamaaCard)).height;
      await tester.pump(const Duration(milliseconds: 390));
      expect(shown(), 0);
      await tester.pump(const Duration(milliseconds: 20));
      await tester.pump(const Duration(milliseconds: 200));
      expect(shown(), 1);
      expect(tester.getSize(find.byType(NamaaCard)).height, height);
    });

    testWidgets('three desktop cards share the width 2, 1, 1', (tester) async {
      await pumpNamaa(
        tester,
        const NamaaCards(
          children: [
            NamaaCard(title: '1'),
            NamaaCard(title: '2'),
            NamaaCard(title: '3'),
          ],
        ),
        platform: desktop,
      );
      final widths = [
        for (final card in tester.widgetList(find.byType(NamaaCard)))
          tester.getSize(find.byWidget(card)).width,
      ];
      expect(widths[0], closeTo(widths[1] * 2, 0.1));
      expect(widths[1], closeTo(widths[2], 0.1));
    });
  });

  group('row', () {
    Widget rows({VoidCallback? onDelete, VoidCallback? onEdit}) =>
        NamaaRowGroup(
          title: 'مجموعة',
          children: [
            for (final name in ['أول', 'تاني'])
              NamaaRow(
                key: ValueKey(name),
                title: name,
                icon: _icon,
                value: 'قيمة',
                onTap: () {},
                actions: [
                  NamaaRowAction.edit(onPressed: onEdit ?? () {}),
                  NamaaRowAction.delete(onPressed: onDelete ?? () {}),
                ],
              ),
          ],
        );

    for (final (platform, height) in [(mobile, 64.0), (desktop, 48.0)]) {
      testWidgets('has the approved height on ${platform.name}', (
        tester,
      ) async {
        await pumpNamaa(tester, rows(), platform: platform);
        expect(tester.getSize(find.byType(NamaaRow).first).height, height);
      });
    }

    testWidgets('a short swipe goes back, a long one opens', (tester) async {
      final haptics = recordHaptics(tester);
      await pumpNamaa(tester, rows(), platform: mobile);
      final start = tester.getTopLeft(find.text('أول')).dx;
      await tester.timedDrag(
        find.text('أول'),
        const Offset(60, 0),
        const Duration(milliseconds: 200),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('أول')).dx, start);
      expect(haptics, isEmpty);

      await tester.timedDrag(
        find.text('أول'),
        const Offset(120, 0),
        const Duration(milliseconds: 200),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('أول')).dx, start + 152);
      expect(haptics, ['selectionClick']);
    });

    testWidgets('one row is open at a time', (tester) async {
      await pumpNamaa(tester, rows(), platform: mobile);
      final start = tester.getTopLeft(find.text('أول')).dx;
      for (final name in ['أول', 'تاني']) {
        await tester.timedDrag(
          find.text(name),
          const Offset(130, 0),
          const Duration(milliseconds: 200),
        );
        await tester.pumpAndSettle();
      }
      expect(tester.getTopLeft(find.text('أول')).dx, start);
      expect(tester.getTopLeft(find.text('تاني')).dx, greaterThan(start + 100));
    });

    testWidgets('delete shuts the trash, folds, then deletes', (tester) async {
      final haptics = recordHaptics(tester);
      var deleted = 0;
      await pumpNamaa(
        tester,
        rows(onDelete: () => deleted++),
        platform: mobile,
      );
      await tester.timedDrag(
        find.text('أول'),
        const Offset(130, 0),
        const Duration(milliseconds: 200),
      );
      await tester.pumpAndSettle();
      haptics.clear();
      await tester.tap(find.text('حذف').first);
      await tester.pump(const Duration(milliseconds: 700));
      expect(haptics, isEmpty);
      await tester.pump(const Duration(milliseconds: 200));
      expect(haptics, ['mediumImpact']);
      expect(deleted, 0);
      await tester.pumpAndSettle();
      expect(deleted, 1);
    });

    // While the trash moves, then while the row folds.
    for (final wait in [300, 900]) {
      testWidgets('leaving the page keeps what was deleted away, $wait', (
        tester,
      ) async {
        var deleted = 0;
        await pumpNamaa(
          tester,
          rows(onDelete: () => deleted++),
          platform: desktop,
        );
        await _mouse(tester, find.byType(NamaaRow).first);
        await tester.tap(find.bySemanticsLabel('حذف').first);
        await tester.pump(Duration(milliseconds: wait));
        await tester.pump(const Duration(milliseconds: 16));
        expect(deleted, 0);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
        expect(deleted, 1);
      });
    }

    testWidgets('a disabled row keeps its actions from the keyboard', (
      tester,
    ) async {
      for (final enabled in [false, true]) {
        var runs = 0;
        await pumpNamaa(
          tester,
          NamaaRow(
            title: 'سطر',
            enabled: enabled,
            actions: [NamaaRowAction.edit(onPressed: () => runs++)],
          ),
          platform: desktop,
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(runs, enabled ? 1 : 0);
      }
    });

    testWidgets('finishing vibrates, more for the last, never for undoing', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      for (final (done, last, expected) in [
        (false, false, ['lightImpact']),
        (false, true, ['successNotification']),
        (true, false, <String>[]),
      ]) {
        haptics.clear();
        await pumpNamaa(
          tester,
          NamaaRow(title: 'مهمة', done: done, onDone: (_) {}, lastLeft: last),
          platform: mobile,
        );
        final row = tester.getRect(find.byType(NamaaRow));
        await tester.tapAt(row.centerRight - const Offset(28, 0));
        await tester.pumpAndSettle();
        expect(haptics, expected);
      }
    });

    testWidgets('the mouse shows the actions in place of the value', (
      tester,
    ) async {
      var edits = 0;
      await pumpNamaa(tester, rows(onEdit: () => edits++), platform: desktop);
      final row = find.byType(NamaaRow).first;
      await _mouse(tester, row);
      final value = find.descendant(
        of: row,
        matching: find.ancestor(
          of: find.text('قيمة'),
          matching: find.byType(AnimatedOpacity),
        ),
      );
      expect(tester.widget<AnimatedOpacity>(value.first).opacity, 0);
      await tester.tap(
        find.descendant(of: row, matching: find.bySemanticsLabel('تعديل')),
      );
      await tester.pumpAndSettle();
      expect(edits, 1);
    });

    testWidgets('a switch row turns on with one press', (tester) async {
      final haptics = recordHaptics(tester);
      bool? value;
      await pumpNamaa(
        tester,
        NamaaRow(title: 'مفتاح', toggled: false, onToggled: (v) => value = v),
        platform: mobile,
      );
      await tester.tap(find.text('مفتاح'));
      await tester.pumpAndSettle();
      expect(value, true);
      expect(haptics, ['lightImpact']);
    });

    testWidgets('the check box finishes it, the row opens it', (tester) async {
      for (final platform in [mobile, desktop]) {
        var done = false;
        var opened = 0;
        await pumpNamaa(
          tester,
          StatefulBuilder(
            builder: (context, setState) => NamaaRow(
              title: 'مكالمة',
              warning: 'امبارح',
              description: '، 4:30 م',
              done: done,
              onDone: (now) => setState(() => done = now),
              onTap: () => opened++,
              marks: const [PhosphorIconsLight.bell],
            ),
          ),
          platform: platform,
        );
        expect(find.text('امبارح، 4:30 م', findRichText: true), findsOneWidget);
        expect(find.byIcon(PhosphorIconsLight.bell), findsOneWidget);
        // The box is at the start: the right in Arabic.
        final row = tester.getRect(find.byType(NamaaRow));
        await tester.tapAt(row.centerRight - const Offset(28, 0));
        await tester.pumpAndSettle();
        expect(done, isTrue);
        expect(opened, 0);
        expect(
          tester.widget<Text>(find.text('مكالمة')).style!.color,
          NamaaColors.light.text2,
        );
        await tester.tapAt(row.center);
        await tester.pumpAndSettle();
        expect(opened, 1);
      }
    });

    testWidgets('the row that is open elsewhere has a ring', (tester) async {
      Finder ring() => find.descendant(
        of: find.byType(NamaaRow),
        matching: find.byWidgetPredicate(
          (w) => w is CustomPaint && w.foregroundPainter != null,
        ),
      );
      for (final current in [false, true]) {
        await pumpNamaa(
          tester,
          NamaaRow(title: 'صف', current: current, onTap: () {}),
          platform: desktop,
        );
        expect(ring(), current ? findsOneWidget : findsNothing);
      }
    });

    testWidgets('big text in English does not overflow', (tester) async {
      await pumpNamaa(
        tester,
        const SingleChildScrollView(
          child: NamaaRow(
            title: 'A title that is quite long for a small phone',
            description: 'And a description that is even longer than that',
            icon: _icon,
            value: 'A long value',
          ),
        ),
        platform: mobile,
        language: 'en',
        textScale: 2,
        size: const Size(320, 640),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('tag, badge and progress', () {
    for (final (platform, height) in [(mobile, 28.0), (desktop, 24.0)]) {
      testWidgets('tag height on ${platform.name}', (tester) async {
        await pumpNamaa(
          tester,
          const NamaaTags(
            children: [
              NamaaTag('شغل'),
              NamaaTag('تم', icon: _icon, tone: NamaaTone.success),
            ],
          ),
          platform: platform,
        );
        for (final tag in tester.widgetList(find.byType(NamaaTag))) {
          expect(tester.getSize(find.byWidget(tag)).height, height);
        }
      });
    }

    for (final (count, text) in [(3, '3'), (99, '99'), (140, '99+')]) {
      testWidgets('badge writes $count as $text', (tester) async {
        await pumpNamaa(
          tester,
          NamaaBadge(count: count, child: _icon),
          platform: mobile,
        );
        expect(find.text(text), findsOneWidget);
      });
    }

    testWidgets('badge hides at zero', (tester) async {
      await pumpNamaa(
        tester,
        const NamaaBadge(count: 0, child: _icon),
        platform: mobile,
      );
      expect(find.text('0'), findsNothing);
    });

    for (final (platform, size) in [(mobile, 120.0), (desktop, 96.0)]) {
      testWidgets('ring on ${platform.name}', (tester) async {
        await pumpNamaa(
          tester,
          const NamaaProgressRing(value: 0.6),
          platform: platform,
        );
        await tester.pumpAndSettle();
        expect(
          tester.getSize(find.byType(NamaaProgressRing)),
          Size.square(size),
        );
        expect(find.text('60%'), findsOneWidget);
      });
    }

    testWidgets('a line says when it is done or stopped', (tester) async {
      await pumpNamaa(
        tester,
        const Column(
          children: [
            NamaaProgressLine(label: 'أول', value: 1),
            NamaaProgressLine(label: 'تاني', value: 0.4, stopped: true),
          ],
        ),
        platform: mobile,
      );
      await tester.pumpAndSettle();
      expect(find.text('خلص'), findsOneWidget);
      expect(find.text('وقف. جرّب تاني'), findsOneWidget);
    });
  });

  group('empty and error', () {
    testWidgets('without an action there is no button', (tester) async {
      await pumpNamaa(
        tester,
        const NamaaEmptyState(icon: _icon, title: 'مفيش حاجة هنا'),
        platform: mobile,
      );
      expect(find.byType(NamaaButton), findsNothing);
      expect(
        tester.getSize(find.byType(NamaaEmptyState)).height,
        greaterThanOrEqualTo(340),
      );
    });

    testWidgets('a retry that fails leaves the vibration to its toast', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      Future<void> pump(NamaaRetryStatus status) => pumpNamaa(
        tester,
        NamaaErrorState(title: 'مشكلة', onRetry: () {}, status: status),
        platform: mobile,
      );
      await pump(NamaaRetryStatus.trying);
      await tester.pump(const Duration(milliseconds: 400));
      await pump(NamaaRetryStatus.idle);
      await tester.pumpAndSettle();
      expect(haptics, isEmpty);
    });
  });
}
