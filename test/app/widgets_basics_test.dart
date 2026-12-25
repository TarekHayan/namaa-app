import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_field.dart';
import 'package:namaa/app/widgets/namaa_glass.dart';
import 'package:namaa/app/widgets/namaa_shortcut.dart';
import 'package:namaa/app/widgets/namaa_surface.dart';
import 'package:namaa/app/widgets/namaa_svg_path.dart';
import 'package:namaa/app/widgets/namaa_toggle.dart';

import '../support/namaa_host.dart';

NamaaSurface _surface(WidgetTester tester, Type of) => tester.widget(
  find.descendant(of: find.byType(of), matching: find.byType(NamaaSurface)),
);

void main() {
  test('reads the path commands of the icons', () {
    final path = namaaSvgPath('M10 10h20v20H10ZM40 40a10 10 0 1 1 0 20');
    expect(path.getBounds().left, 10);
    expect(path.contains(const Offset(20, 20)), isTrue);
    expect(() => namaaSvgPath('M0 0S1 1 2 2'), throwsFormatException);
  });

  testWidgets('every icon moves and rests, and rests at once when still', (
    tester,
  ) async {
    Widget icons({int play = 0}) => Wrap(
      children: [
        for (final icon in NamaaActionIcons.values)
          NamaaActionIcon(icon, play: play),
      ],
    );
    await pumpNamaa(tester, icons(), platform: mobile);
    expect(tester.hasRunningAnimations, isFalse);
    await pumpNamaa(tester, icons(play: 1), platform: mobile);
    for (var i = 0; i < 24; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.hasRunningAnimations, isFalse);
    await pumpNamaa(tester, icons(play: 2), platform: mobile, still: true);
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    expect(tester.takeException(), isNull);
  });

  group('glass', () {
    const glass = NamaaGlass(radius: 28, child: _Colors());

    testWidgets('changes the secondary colors of its content', (tester) async {
      await pumpNamaa(tester, glass, platform: mobile);
      expect(_Colors.seen.text2, NamaaColors.light.glassText2);
      expect(_Colors.seen.fill, NamaaColors.light.glassSoft);
    });

    testWidgets('is solid with high contrast', (tester) async {
      await pumpNamaa(tester, glass, platform: mobile, highContrast: true);
      expect(_Colors.seen.text2, NamaaColors.light.text2);
      expect(
        tester.widget<BackdropFilter>(find.byType(BackdropFilter)).enabled,
        isFalse,
      );
    });

    testWidgets('a desktop draws it once before the first menu', (
      tester,
    ) async {
      for (final (platform, pieces) in [(desktop, 2), (mobile, 0)]) {
        await pumpNamaa(tester, const NamaaGlassWarmUp(), platform: platform);
        expect(find.byType(NamaaGlass), findsNWidgets(pieces));
      }
    });

    testWidgets('is solid on a slow device', (tester) async {
      await pumpNamaa(
        tester,
        const NamaaEffects(solidGlass: true, child: glass),
        platform: mobile,
      );
      expect(_Colors.seen.fill, NamaaColors.light.fill);
    });
  });

  group('button', () {
    for (final (platform, small, height) in const [
      (mobile, false, 56.0),
      (mobile, true, 40.0),
      (desktop, false, 36.0),
      (desktop, true, 28.0),
    ]) {
      testWidgets('is $height high on ${platform.name}, small: $small', (
        tester,
      ) async {
        await pumpNamaa(
          tester,
          NamaaButton(label: 'احفظ', small: small, onPressed: () {}),
          platform: platform,
        );
        expect(tester.getSize(find.byType(NamaaSurface)).height, height);
        if (platform == mobile) {
          expect(
            tester.getSize(find.byType(NamaaButton)).height,
            greaterThanOrEqualTo(48),
          );
        }
      });
    }

    testWidgets('keeps its width while busy, ignores presses, then succeeds', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      var presses = 0;
      Future<double> show(NamaaButtonStatus status) async {
        await pumpNamaa(
          tester,
          NamaaButton(
            label: 'احفظ',
            work: NamaaWork.save,
            status: status,
            onPressed: () => presses++,
          ),
          platform: mobile,
        );
        await tester.pump(NamaaMotion.baseEnter);
        return tester.getSize(find.byType(NamaaSurface)).width;
      }

      final width = await show(NamaaButtonStatus.idle);
      expect(await show(NamaaButtonStatus.busy), width);
      await tester.tap(find.byType(NamaaButton));
      expect(presses, 0);
      expect(find.bySemanticsLabel('بيحفظ'), findsOneWidget);
      expect(haptics, isEmpty);
      expect(await show(NamaaButtonStatus.done), width);
      expect(haptics, ['successNotification']);
    });

    testWidgets('shows a dashed edge when disabled', (tester) async {
      await pumpNamaa(
        tester,
        const NamaaButton(label: 'احفظ', onPressed: null),
        platform: desktop,
      );
      expect(_surface(tester, NamaaButton).dashed, isTrue);
    });

    testWidgets('runs by its shortcut on desktop only', (tester) async {
      for (final (platform, expected) in [(desktop, 1), (mobile, 0)]) {
        var presses = 0;
        await pumpNamaa(
          tester,
          NamaaButton(
            label: 'احفظ',
            shortcut: NamaaShortcut.save,
            onPressed: () => presses++,
          ),
          platform: platform,
        );
        await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.control);
        expect(presses, expected);
        expect(
          find.text('Ctrl S'),
          expected == 1 ? findsOneWidget : findsNothing,
        );
      }
    });

    testWidgets('an icon shows its name under the mouse', (tester) async {
      await pumpNamaa(
        tester,
        NamaaIconButton(
          icon: const SizedBox(),
          label: 'ضيف مهمة',
          onPressed: () {},
        ),
        platform: desktop,
      );
      expect(find.text('ضيف مهمة'), findsNothing);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(find.byType(NamaaIconButton)));
      await tester.pumpAndSettle();
      expect(find.text('ضيف مهمة'), findsOneWidget);
    });
  });

  group('field', () {
    testWidgets('writes 123 for the Arabic digits, but not in a password', (
      tester,
    ) async {
      final amount = TextEditingController();
      final password = TextEditingController();
      addTearDown(amount.dispose);
      addTearDown(password.dispose);
      await pumpNamaa(
        tester,
        Column(
          children: [
            NamaaField(
              label: 'المبلغ',
              kind: NamaaFieldKind.amount,
              controller: amount,
            ),
            NamaaField(
              label: 'كلمة السر',
              kind: NamaaFieldKind.password,
              controller: password,
            ),
          ],
        ),
        platform: mobile,
      );
      await tester.enterText(find.byType(EditableText).first, '١٢٣٫٥');
      await tester.enterText(find.byType(EditableText).last, '١٢٣');
      expect(amount.text, '123.5');
      expect(password.text, '١٢٣');
    });

    testWidgets('takes no room for an error before there is one', (
      tester,
    ) async {
      final form = GlobalKey<FormState>();
      await pumpNamaa(
        tester,
        Form(
          key: form,
          child: NamaaField(label: 'الاسم', validator: (_) => 'الاسم فاضي'),
        ),
        platform: desktop,
      );
      double height() => tester.getSize(find.byType(NamaaField)).height;
      expect(height(), NamaaDesktop.field);
      form.currentState!.validate();
      await tester.pumpAndSettle();
      expect(height(), NamaaDesktop.field + NamaaSpace.s1 + 18);
    });

    testWidgets('says that it can stay empty', (tester) async {
      for (final platform in [mobile, desktop]) {
        await pumpNamaa(
          tester,
          const NamaaField(label: 'ملاحظة', optional: true),
          platform: platform,
        );
        expect(
          find.textContaining('(اختياري)', findRichText: true),
          findsOneWidget,
        );
      }
    });

    testWidgets('says the error on leaving, and drops it once fixed', (
      tester,
    ) async {
      final other = FocusNode();
      addTearDown(other.dispose);
      await pumpNamaa(
        tester,
        Column(
          children: [
            NamaaField(
              label: 'الاسم',
              validator: (text) => text.isEmpty ? 'اكتب الاسم' : null,
            ),
            Focus(focusNode: other, child: const SizedBox()),
          ],
        ),
        platform: desktop,
      );
      await tester.tap(find.byType(EditableText));
      await tester.pumpAndSettle();
      expect(find.text('اكتب الاسم'), findsNothing);
      other.requestFocus();
      await tester.pumpAndSettle();
      expect(find.text('اكتب الاسم'), findsOneWidget);
      expect(
        tester.widget<NamaaSurface>(find.byType(NamaaSurface)).line,
        NamaaColors.light.danger,
      );
      await tester.enterText(find.byType(EditableText), 'سارة');
      await tester.pumpAndSettle();
      expect(find.text('اكتب الاسم'), findsNothing);
    });

    testWidgets('clears, and shows the password', (tester) async {
      final controller = TextEditingController(text: 'كلام');
      addTearDown(controller.dispose);
      await pumpNamaa(
        tester,
        Column(
          children: [
            NamaaField(label: 'الاسم', controller: controller),
            const NamaaField(label: 'كلمة السر', kind: NamaaFieldKind.password),
          ],
        ),
        platform: mobile,
      );
      await tester.tap(find.bySemanticsLabel('امسح'));
      await tester.pump();
      expect(controller.text, isEmpty);
      EditableText password() => tester.widget(find.byType(EditableText).last);
      expect(password().obscureText, isTrue);
      await tester.tap(find.bySemanticsLabel('ورّيني كلمة السر'));
      await tester.pump();
      expect(password().obscureText, isFalse);
      await tester.pumpAndSettle();
    });

    testWidgets('grows with double text and does not overflow', (tester) async {
      for (final platform in [mobile, desktop]) {
        await pumpNamaa(
          tester,
          const NamaaField(label: 'اسم المهمة', help: 'اسم قصير وواضح'),
          platform: platform,
          textScale: 2,
          size: const Size(320, 640),
        );
        expect(tester.takeException(), isNull);
      }
    });
  });

  group('toggle', () {
    testWidgets('the whole row turns a switch, with a light vibration', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      bool? value;
      await pumpNamaa(
        tester,
        NamaaToggle(
          label: 'التنبيهات',
          value: false,
          onChanged: (v) => value = v,
        ),
        platform: mobile,
      );
      await tester.tap(find.text('التنبيهات'));
      expect(value, isTrue);
      expect(haptics, ['lightImpact']);
      await pumpNamaa(
        tester,
        NamaaToggle(
          label: 'التنبيهات',
          value: false,
          error: 'ما اتحفظش',
          onChanged: (_) {},
        ),
        platform: mobile,
      );
      expect(haptics.last, 'errorNotification');
      await tester.pumpAndSettle();
    });

    testWidgets('vibrations can be turned off', (tester) async {
      final haptics = recordHaptics(tester);
      for (final on in [false, true]) {
        await pumpNamaa(
          tester,
          NamaaEffects(
            haptics: on,
            child: NamaaToggle(
              label: 'فكّرني',
              value: false,
              onChanged: (_) {},
            ),
          ),
          platform: mobile,
        );
        await tester.tap(find.text('فكّرني'));
        await tester.pumpAndSettle();
        expect(haptics, hasLength(on ? 1 : 0));
      }
    });

    testWidgets('a check box has no vibration', (tester) async {
      final haptics = recordHaptics(tester);
      await pumpNamaa(
        tester,
        NamaaToggle(
          kind: NamaaToggleKind.check,
          label: 'موافق',
          value: false,
          onChanged: (_) {},
        ),
        platform: mobile,
      );
      await tester.tap(find.text('موافق'));
      expect(haptics, isEmpty);
    });

    testWidgets('arrows move between radio circles and skip disabled ones', (
      tester,
    ) async {
      var value = 1;
      await pumpNamaa(
        tester,
        StatefulBuilder(
          builder: (context, set) => NamaaRadioGroup<int>(
            value: value,
            onChanged: (v) => set(() => value = v),
            options: const [
              NamaaRadioOption(value: 1, label: 'واحد'),
              NamaaRadioOption(value: 2, label: 'اتنين', enabled: false),
              NamaaRadioOption(value: 3, label: 'تلاتة'),
            ],
          ),
        ),
        platform: desktop,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      // Left goes forward in Arabic.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(value, 3);
    });
  });
}

class _Colors extends StatelessWidget {
  const _Colors();

  static late NamaaColors seen;

  @override
  Widget build(BuildContext context) {
    seen = NamaaColors.of(context);
    return const SizedBox.square(dimension: 80);
  }
}
