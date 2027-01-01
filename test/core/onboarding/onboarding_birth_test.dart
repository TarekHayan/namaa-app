import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/core/onboarding/birth/date_inputs.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft.dart';
import 'package:namaa/core/onboarding/stretch_word.dart';
import 'package:namaa/foundation/account/about_user.dart';
import 'package:namaa/foundation/account/account_state.dart';

import '../../support/namaa_host.dart' show recordHaptics;
import '../../support/real_fonts.dart';
import 'onboarding_host.dart';

OnboardingDraft _at({
  String day = '',
  String month = '',
  String year = '',
  Gender gender = Gender.female,
  String first = 'سارة',
}) => OnboardingDraft(
  step: OnboardingStep.birthDate,
  firstName: first,
  familyName: 'محمود',
  gender: gender,
  day: day,
  month: month,
  year: year,
);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadRealFonts();
  });

  Finder button() => find.byKey(const Key('finish_button'));
  Finder clear() => find.byKey(const Key('clear_button'));
  Finder monthName() => find.byKey(const Key('month_name'));

  String digits(WidgetTester tester, String box) =>
      tester.widget<Text>(find.byKey(Key('digits_$box'))).data!;

  /// What a field holds, without the mark of the phone.
  String held(OnboardingHost host, String box) =>
      host.text(box).text.replaceAll(emptyMark, '');

  Color underline(WidgetTester tester, String box) =>
      (tester
                  .widget<DecoratedBox>(
                    find.descendant(
                      of: find.byKey(Key('underline_$box')),
                      matching: find.byType(DecoratedBox),
                    ),
                  )
                  .decoration
              as BoxDecoration)
          .color!;

  Future<void> press(WidgetTester tester, OnboardingHost host) async {
    await tester.ensureVisible(button());
    await tester.pump();
    await tester.tap(button());
    await host.rest();
  }

  Future<void> failSaving(OnboardingHost host) => host.db.customStatement(
    'CREATE TRIGGER fail BEFORE DELETE ON onboarding_drafts '
    "BEGIN SELECT RAISE(ABORT, 'no'); END",
  );

  for (final platform in [mobile, desktop]) {
    for (final language in ['ar', 'en']) {
      testWidgets('typing fills the date and saves it, $platform $language', (
        tester,
      ) async {
        var handed = 0;
        final host = await pumpOnboarding(
          tester,
          platform: platform,
          language: language,
          draft: _at(),
          onDone: () => handed++,
        );
        expect(host.focused('day'), true);
        await host.write('day', '23');
        expect(host.focused('month'), true);
        await host.write('month', '١٢');
        expect(host.focused('year'), true);
        await host.write('year', '1998');
        await host.rest();
        expect(digits(tester, 'day'), '23');
        // The computer shows the name of a month that was left.
        if (platform == mobile) expect(digits(tester, 'month'), '12');
        expect(monthName(), platform == mobile ? findsNothing : findsOneWidget);
        expect(digits(tester, 'year'), '1998');
        expect((await host.kept())!.year, '1998');

        await tester.ensureVisible(button());
        await tester.pump();
        await tester.tap(button());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          tester.widget<NamaaButton>(button()).status,
          NamaaButtonStatus.done,
        );
        // The button says it in words.
        expect(find.text(language == 'ar' ? 'اتحفظ' : 'Saved'), findsOneWidget);
        await host.opens();
        expect(handed, 0);
        await host.greeted();
        expect(handed, 1);
        expect(await host.kept(), null);
        final about = await host.about();
        expect(about.birthDate, const BirthDate(1998, 12, 23));
        expect(about.gender, Gender.female);
        expect(about.firstName, 'سارة');
        await host.close();
      });
    }

    testWidgets('paste, separators and Backspace, $platform', (tester) async {
      final host = await pumpOnboarding(
        tester,
        platform: platform,
        draft: _at(),
      );
      await host.write('day', '3 ');
      expect(host.focused('month'), true);
      expect(held(host, 'day'), '3');
      if (platform == mobile) {
        // The mark of the empty field is rubbed out.
        await host.write('month', '');
      } else {
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.pump();
      }
      expect(host.focused('day'), true);
      await host.write('day', '23/12/1998');
      await host.rest();
      expect(
        (held(host, 'day'), held(host, 'month'), held(host, 'year')),
        ('23', '12', '1998'),
      );
      expect(host.focused('year'), true);
      await host.close();
    });

    testWidgets('a refused digit flies, ticks and stays out, $platform', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      final host = await pumpOnboarding(
        tester,
        platform: platform,
        draft: _at(),
      );
      await host.write('day', '3');
      await host.write('day', '39');
      await tester.pump(const Duration(milliseconds: 100));
      expect(held(host, 'day'), '3');
      expect(find.text('9'), findsOneWidget);
      expect(haptics, platform == mobile ? hasLength(1) : isEmpty);
      await host.rest();
      expect(find.text('9'), findsNothing);
      await host.write('year', '3');
      expect(find.text('السنة 4 أرقام، زي 1998'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      expect(find.text('السنة 4 أرقام، زي 1998'), findsNothing);
      await host.close();
    });

    testWidgets('a day that the month does not have, $platform', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      final host = await pumpOnboarding(
        tester,
        platform: platform,
        draft: _at(),
      );
      await host.write('day', '30');
      await host.write('month', '2');
      await host.rest();
      expect(find.text('فبراير مفيهوش يوم 30'), findsOneWidget);
      expect(underline(tester, 'day'), underline(tester, 'month'));
      final wrong = underline(tester, 'year');
      expect(haptics, platform == mobile ? hasLength(1) : isEmpty);
      await host.write('day', '2');
      await host.rest();
      expect(find.text('فبراير مفيهوش يوم 30'), findsNothing);
      expect(underline(tester, 'year'), isNot(wrong));

      await host.write('day', '29');
      await host.write('month', '02');
      await host.write('year', '1999');
      await host.rest();
      expect(find.text('فبراير 1999 مفيهوش يوم 29'), findsOneWidget);
      await host.close();
    });

    testWidgets('the button says what is missing and goes there, $platform', (
      tester,
    ) async {
      for (final (draft, said, box) in [
        (_at(day: '23', month: '12'), 'اكتبي السنة كمان', 'year'),
        (_at(day: '23'), 'التاريخ مش كامل', 'month'),
        (_at(day: '2', month: '1', year: '2027'), 'التاريخ مش مظبوط', 'day'),
      ]) {
        final host = await pumpOnboarding(
          tester,
          platform: platform,
          draft: draft,
        );
        expect(find.text(said), findsNothing);
        await press(tester, host);
        expect(find.text(said), findsOneWidget, reason: said);
        expect(host.focused(box), true, reason: said);
        await press(tester, host);
        expect(find.text(said), findsOneWidget);
        await host.close();
      }
    });

    testWidgets('the clear button empties the three, $platform', (
      tester,
    ) async {
      final host = await pumpOnboarding(
        tester,
        platform: platform,
        draft: _at(day: '23', month: '12', year: '1998'),
      );
      final size = tester.getSize(clear());
      expect(size.width, platform == mobile ? 48 : 44);
      await tester.tap(clear());
      await host.rest();
      expect(clear(), findsNothing);
      expect(host.focused('day'), true);
      final kept = (await host.kept())!;
      expect((kept.day, kept.month, kept.year), ('', '', ''));
      await host.close();
    });

    testWidgets('a saving that fails keeps all and is tried again, $platform', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      var handed = 0;
      final host = await pumpOnboarding(
        tester,
        platform: platform,
        draft: _at(day: '23', month: '12', year: '1998'),
        onDone: () => handed++,
      );
      await failSaving(host);
      await press(tester, host);
      // The error is reported as the others of the app.
      expect(host.who.heard.errors, hasLength(1));
      tester.takeException();
      expect(find.text('حصلت مشكلة. جرّبي تاني.'), findsOneWidget);
      expect(tester.widget<NamaaButton>(button()).focusNode!.hasFocus, true);
      expect(haptics, platform == mobile ? hasLength(1) : isEmpty);
      expect((await host.kept())!.year, '1998');
      expect((await host.about()).birthDate, null);
      expect(handed, 0);
      await host.db.customStatement('DROP TRIGGER fail');
      await press(tester, host);
      expect(find.text('حصلت مشكلة. جرّبي تاني.'), findsNothing);
      await host.opens();
      await host.greeted();
      expect(handed, 1);
      expect(await host.kept(), null);
      await host.close();
    });

    testWidgets('a man and a woman are spoken to, $platform', (tester) async {
      for (final (gender, words, why) in [
        (Gender.male, 'كمّل', 'عشان نقولك كل سنة وإنت طيب'),
        (Gender.female, 'كمّلي', 'عشان نقولك كل سنة وإنتي طيبة'),
      ]) {
        final host = await pumpOnboarding(
          tester,
          platform: platform,
          draft: _at(gender: gender),
        );
        expect(tester.widget<NamaaButton>(button()).label, words);
        expect(find.textContaining(why, findRichText: true), findsOneWidget);
        await host.close();
      }
    });
  }

  testWidgets('the arrows go to the box on that side, Enter is the button', (
    tester,
  ) async {
    for (final (language, toMonth, back) in [
      ('ar', LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.arrowRight),
      ('en', LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.arrowLeft),
    ]) {
      final host = await pumpOnboarding(
        tester,
        platform: desktop,
        language: language,
        draft: _at(),
      );
      await tester.sendKeyEvent(toMonth);
      await tester.pump();
      expect(host.focused('month'), true, reason: language);
      await tester.sendKeyEvent(back);
      await tester.pump();
      expect(host.focused('day'), true, reason: language);
      await host.write('day', '23');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await host.rest();
      expect(host.focused('month'), true);
      expect(
        find.text(
          language == 'ar' ? 'التاريخ مش كامل' : 'This date is not complete',
        ),
        findsOneWidget,
      );
      await host.close();
    }
  });

  testWidgets('leaving the whole date says what is wrong with it', (
    tester,
  ) async {
    final host = await pumpOnboarding(tester, platform: desktop, draft: _at());
    await host.write('day', '23');
    await host.write('month', '12');
    await host.rest();
    expect(find.text('اكتبي السنة كمان'), findsNothing);
    FocusManager.instance.primaryFocus!.unfocus();
    await host.rest();
    expect(find.text('اكتبي السنة كمان'), findsOneWidget);
    await host.close();
  });

  testWidgets('a press of the mouse on another box does not leave the date', (
    tester,
  ) async {
    final host = await pumpOnboarding(tester, platform: desktop, draft: _at());
    await host.write('day', '23');
    await host.write('month', '12');
    await host.rest();
    final press = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('field_day'))),
      kind: PointerDeviceKind.mouse,
    );
    await host.rest();
    expect(find.text('اكتبي السنة كمان'), findsNothing);
    await press.up();
    await host.rest();
    expect(host.focused('day'), true);
    expect(find.text('اكتبي السنة كمان'), findsNothing);

    // Outside all the boxes the date is left.
    final out = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('birth_question'))),
      kind: PointerDeviceKind.mouse,
    );
    await out.up();
    await host.rest();
    expect(host.focused('day'), false);
    expect(find.text('اكتبي السنة كمان'), findsOneWidget);
    await host.close();
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('the computer names the arrow and the clear button', (
    tester,
  ) async {
    final host = await pumpOnboarding(
      tester,
      platform: desktop,
      draft: _at(day: '23'),
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    for (final (key, name) in [
      ('back_button', 'رجوع'),
      ('clear_button', 'مسح التاريخ'),
    ]) {
      expect(find.text(name), findsNothing);
      await mouse.moveTo(tester.getCenter(find.byKey(Key(key))));
      await host.rest();
      expect(find.text(name), findsOneWidget);
      // Beside the arrow, not over the name of the person under it.
      if (key == 'back_button') {
        final arrow = tester.getRect(find.byKey(Key(key)));
        expect(tester.getRect(find.text(name)).bottom, lessThan(arrow.bottom));
      }
      await mouse.moveTo(Offset.zero);
      await host.rest();
    }
    await mouse.removePointer();
    await host.close();
  });

  testWidgets('Esc goes back with what was written kept', (tester) async {
    final host = await pumpOnboarding(
      tester,
      platform: desktop,
      draft: _at(day: '23'),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await host.rest();
    expect((await host.kept())!.step, OnboardingStep.gender);
    expect((await host.kept())!.day, '23');
    await host.close();
  });

  testWidgets('nothing moves while saving or once saved', (tester) async {
    final host = await pumpOnboarding(
      tester,
      platform: desktop,
      draft: _at(day: '23', month: '12', year: '1998'),
    );
    await tester.tap(button());
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.tap(find.byKey(const Key('back_button')));
    await host.rest();
    expect(await host.kept(), null);
    expect(find.byKey(const Key('birth_question')), findsOneWidget);
    await host.close();
  });

  testWidgets('a month that was left shows its name on the computer', (
    tester,
  ) async {
    for (final (language, month) in [('ar', 'ديسمبر'), ('en', 'Dec')]) {
      final host = await pumpOnboarding(
        tester,
        platform: desktop,
        language: language,
        draft: _at(day: '23', month: '12'),
      );
      // The first word of the page, before the names.
      final word = tester
          .widget<StretchWord>(
            find.descendant(
              of: monthName(),
              matching: find.byType(StretchWord),
            ),
          )
          .controller;
      expect(word.text, month);
      expect(find.byKey(const Key('digits_month')), findsNothing);
      await tester.tap(find.byKey(const Key('field_month')));
      await host.rest();
      expect(monthName(), findsNothing);
      expect(digits(tester, 'month'), '12');
      await host.close();
    }
  });

  testWidgets('a phone shows the number of the month', (tester) async {
    final host = await pumpOnboarding(tester, draft: _at(month: '12'));
    expect(monthName(), findsNothing);
    expect(digits(tester, 'month'), '12');
    await host.close();
  });

  testWidgets('the keyboard takes the small name and leaves the question', (
    tester,
  ) async {
    final host = await pumpOnboarding(
      tester,
      draft: _at(),
      keyboard: const EdgeInsets.only(bottom: 300),
    );
    expect(tester.getTopLeft(find.byKey(const Key('birth_question'))).dy, 64);
    final name = tester.widget<AnimatedOpacity>(
      find
          .ancestor(
            of: find.byType(StretchWord).first,
            matching: find.byType(AnimatedOpacity),
          )
          .first,
    );
    expect(name.opacity, 0);
    await host.close();
  });

  testWidgets('with Reduce Motion nothing moves, and saving still works', (
    tester,
  ) async {
    var handed = 0;
    final host = await pumpOnboarding(
      tester,
      platform: desktop,
      still: true,
      draft: _at(day: '23', month: '12', year: '1998'),
      onDone: () => handed++,
    );
    await host.write('day', '45');
    await tester.pump();
    expect(find.text('45'), findsNothing);
    await press(tester, host);
    await host.opens();
    await host.greeted();
    expect(handed, 1);
    await host.close();
  });

  testWidgets('opened when the app is open already, it ends at once', (
    tester,
  ) async {
    var done = 0;
    final host = await pumpOnboarding(
      tester,
      open: true,
      draft: _at(),
      onDone: () => done++,
    );
    expect(done, 1);
    expect(await host.kept(), null);
    await host.close();
  });

  testWidgets('a saving that fails after the answers came from elsewhere ends '
      'at once', (tester) async {
    var done = 0;
    final host = await pumpOnboarding(
      tester,
      draft: _at(day: '23', month: '12', year: '1998'),
      onDone: () => done++,
    );
    await failSaving(host);
    await tester.ensureVisible(button());
    await tester.pump();
    await tester.tap(button());
    // While it is on its way it counts as saved here.
    host.who.now(SignedIn(host.account));
    await host.rest();
    tester.takeException();
    expect(done, 1);
    await host.close();
  });

  for (final size in const [Size(390, 844), Size(360, 640), Size(880, 600)]) {
    testWidgets('large text fits, $size', (tester) async {
      final host = await pumpOnboarding(
        tester,
        platform: size.width < 500 ? mobile : desktop,
        size: size,
        textScale: 2,
        draft: _at(day: '23', month: '12'),
      );
      await press(tester, host);
      expect(tester.takeException(), isNull);
      expect(find.text('اكتبي السنة كمان'), findsOneWidget);
      await host.close();
    });
  }

  testWidgets('the screen reader hears the boxes, in order', (tester) async {
    final semantics = tester.ensureSemantics();
    final host = await pumpOnboarding(tester, draft: _at());
    for (final name in ['اليوم', 'الشهر', 'السنة']) {
      expect(find.bySemanticsLabel(name), findsOneWidget, reason: name);
    }
    expect(find.bySemanticsLabel('مسح التاريخ'), findsNothing);
    await host.write('day', '2');
    await host.rest();
    expect(find.bySemanticsLabel('مسح التاريخ'), findsOneWidget);
    semantics.dispose();
    await host.close();
  });
}
