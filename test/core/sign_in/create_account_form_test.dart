import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/navigation/namaa_router.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_field.dart';
import 'package:namaa/app/widgets/namaa_link.dart';
import 'package:namaa/app/widgets/namaa_password_rules.dart';
import 'package:namaa/app/widgets/namaa_plant.dart';
import 'package:namaa/core/sign_in/pieces/code_boxes.dart';
import 'package:namaa/core/sign_in/pieces/form_news.dart';
import 'package:namaa/core/sign_in/potted_plant.dart';
import 'package:namaa/core/welcome/stage/welcome_words.dart';
import 'package:namaa/foundation/account/password_rule.dart';
import 'package:namaa/foundation/account/sign_in_problem.dart';
import 'package:namaa/l10n/namaa_strings_ar.dart';
import 'package:namaa/l10n/namaa_strings_en.dart';

import '../../support/app_host.dart';
import '../../support/namaa_host.dart';
import '../../support/real_fonts.dart';
import 'sign_in_host.dart';

TextField _field(WidgetTester tester, String field) =>
    tester.widget(inputOf(field));
bool _focused(WidgetTester tester, String field) =>
    _field(tester, field).focusNode!.hasFocus;

Future<void> _write(
  WidgetTester tester, [
  String email = 'nour@mail.com',
  String password = 'namaa#2026',
]) async {
  await tester.enterText(inputOf('field_email'), email);
  await tester.enterText(inputOf('field_password'), password);
  await tester.pump();
}

Future<void> _press(WidgetTester tester) async {
  await tester.tap(byName('main_button'));
  await tester.pump();
  await tester.pump();
}

/// The box of a field with its label, without the line under it.
Rect _box(WidgetTester tester, String field) {
  final box = tester.getRect(
    find.descendant(of: byName(field), matching: find.byType(NamaaFieldBox)),
  );
  return Rect.fromLTRB(
    box.left,
    tester.getRect(byName(field)).top,
    box.right,
    box.bottom,
  );
}

/// The line under the password, without the room above it.
Rect _hint(WidgetTester tester) {
  final note = tester.getRect(
    find.descendant(
      of: byName('field_password'),
      matching: find.byType(NamaaFieldNote),
    ),
  );
  return Rect.fromLTWH(note.left, note.top + 4, note.width, note.height - 4);
}

/// From `layout.json` of the approved design, in Arabic.
const _layout = [
  (
    mobile,
    Size(390, 844),
    [
      [113.0, 56.0, 164.0, 164.0],
      [24.0, 220.0, 342.0, 40.0],
      [24.0, 264.0, 342.0, 28.0],
      [24.0, 316.0, 342.0, 88.0],
      [24.0, 420.0, 342.0, 88.0],
      [239.1, 512.0, 102.9, 22.0],
      [183.6, 512.0, 39.5, 22.0],
      [100.8, 512.0, 66.8, 22.0],
      [24.0, 558.0, 342.0, 56.0],
      [24.0, 630.0, 342.0, 22.0],
      [24.0, 668.0, 342.0, 56.0],
      [24.0, 780.0, 342.0, 48.0],
      [24.0, 12.0, 112.0, 48.0],
    ],
  ),
  (
    mobile,
    Size(360, 640),
    [
      [156.0, 12.0, 48.0, 48.0],
      [24.0, 72.0, 312.0, 40.0],
      [24.0, 116.0, 312.0, 28.0],
      [24.0, 160.0, 312.0, 88.0],
      [24.0, 260.0, 312.0, 88.0],
      [209.1, 352.0, 102.9, 22.0],
      [153.6, 352.0, 39.5, 22.0],
      [70.8, 352.0, 66.8, 22.0],
      [24.0, 390.0, 312.0, 56.0],
      [24.0, 462.0, 312.0, 22.0],
      [24.0, 500.0, 312.0, 56.0],
      [24.0, 576.0, 312.0, 48.0],
      [24.0, 12.0, 112.0, 48.0],
    ],
  ),
  (
    mobile,
    Size(430, 932),
    [
      [129.0, 56.0, 172.0, 172.0],
      [24.0, 228.0, 382.0, 40.0],
      [24.0, 272.0, 382.0, 28.0],
      [24.0, 324.0, 382.0, 88.0],
      [24.0, 428.0, 382.0, 88.0],
      [279.1, 520.0, 102.9, 22.0],
      [223.6, 520.0, 39.5, 22.0],
      [140.8, 520.0, 66.8, 22.0],
      [24.0, 566.0, 382.0, 56.0],
      [24.0, 638.0, 382.0, 22.0],
      [24.0, 676.0, 382.0, 56.0],
      [24.0, 868.0, 382.0, 48.0],
      [24.0, 12.0, 112.0, 48.0],
    ],
  ),
  (
    desktop,
    Size(1280, 800),
    [
      [106.7, 240.0, 320.0, 320.0],
      [646.7, 154.0, 520.0, 58.0],
      [646.7, 216.0, 520.0, 30.0],
      [646.7, 278.0, 520.0, 60.0],
      [646.7, 354.0, 520.0, 60.0],
      [1039.8, 418.0, 102.9, 22.0],
      [976.3, 418.0, 39.5, 22.0],
      [885.5, 418.0, 66.8, 22.0],
      [646.7, 464.0, 520.0, 56.0],
      [646.7, 536.0, 520.0, 22.0],
      [646.7, 574.0, 520.0, 56.0],
      [646.7, 646.0, 520.0, 40.0],
      [24.0, 16.0, 102.0, 36.0],
    ],
  ),
  (
    desktop,
    Size(1920, 936),
    [
      [200.0, 268.0, 400.0, 400.0],
      [1060.0, 195.0, 600.0, 68.0],
      [1060.0, 267.0, 600.0, 34.0],
      [1060.0, 341.0, 600.0, 68.0],
      [1060.0, 425.0, 600.0, 68.0],
      [1529.1, 497.0, 102.9, 22.0],
      [1465.6, 497.0, 39.5, 22.0],
      [1374.8, 497.0, 66.8, 22.0],
      [1060.0, 543.0, 600.0, 64.0],
      [1060.0, 623.0, 600.0, 22.0],
      [1060.0, 661.0, 600.0, 64.0],
      [1060.0, 741.0, 600.0, 40.0],
      [24.0, 16.0, 102.0, 36.0],
    ],
  ),
  (
    desktop,
    Size(880, 600),
    [
      [53.3, 170.0, 260.0, 260.0],
      [406.7, 93.0, 433.3, 50.0],
      [406.7, 147.0, 433.3, 28.0],
      [406.7, 191.0, 433.3, 52.0],
      [406.7, 255.0, 433.3, 52.0],
      [713.1, 311.0, 102.9, 22.0],
      [649.6, 311.0, 39.5, 22.0],
      [558.8, 311.0, 66.8, 22.0],
      [406.7, 345.0, 433.3, 48.0],
      [406.7, 405.0, 433.3, 22.0],
      [406.7, 439.0, 433.3, 48.0],
      [406.7, 491.0, 433.3, 40.0],
      [24.0, 16.0, 102.0, 36.0],
    ],
  ),
];

Map<String, Rect> _places(WidgetTester tester) => {
  'plant_box': rectOf(tester, 'plant_box'),
  'title': rectOf(tester, 'title'),
  // The words have the 4 above them inside the part that rises.
  'sentence': rectOf(tester, 'sentence'),
  'field_email': _box(tester, 'field_email'),
  'field_password': _box(tester, 'field_password'),
  for (final rule in PasswordRule.values)
    rule.name: tester.getRect(find.byKey(ValueKey(rule))),
  'main_button': rectOf(tester, 'main_button'),
  'or_line': rectOf(tester, 'or_line'),
  'google': rectOf(tester, 'google'),
  'bottom_line': rectOf(tester, 'bottom_line'),
  'language_button': rectOf(tester, 'language_button'),
};

bool _missing(WidgetTester tester) =>
    tester.widget<NamaaPasswordRules>(find.byType(NamaaPasswordRules)).missing;

void main() {
  final ar = NamaaStringsAr();
  final en = NamaaStringsEn();
  final plant = NamaaPlantOnItsWay(
    box: const Rect.fromLTWH(95, 250, 200, 200),
    scale: 1,
    sway: NamaaPlantSway(),
    ringAt: const Offset(195, 350),
    ringSince: 240,
  );
  setUpAll(loadRealFonts);

  group('everything is where the design says', () {
    for (final (platform, size, boxes) in _layout) {
      testWidgets('at ${size.width.toInt()} by ${size.height.toInt()}', (
        tester,
      ) async {
        await pumpSignIn(tester, platform: platform, size: size);
        await _write(tester);
        await tester.pump(const Duration(seconds: 1));
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump();
        var i = 0;
        // The design's picture of a word has wider spaces than the font, so
        // each rule is measured from the end of the one before it.
        var narrower = 0.0;
        for (final MapEntry(:key, :value) in _places(tester).entries) {
          final box = [...boxes[i++]];
          if (PasswordRule.values.any((rule) => rule.name == key)) {
            narrower += box[2] - value.width;
            box[0] += narrower;
          }
          // The button of the language, which is Welcome's, is as wide as its
          // word: 7 wider than the design's picture of it.
          if (key == 'language_button') box[2] += 6.9;
          near(value, box, key);
        }
        expect(tester.takeException(), isNull);
      });
    }

    for (final (platform, size, boxes) in [_layout[0], _layout[3]]) {
      testWidgets('mirrored in English on ${platform.name}', (tester) async {
        await pumpSignIn(
          tester,
          platform: platform,
          size: size,
          language: 'en',
        );
        var i = 0;
        for (final MapEntry(:key, :value) in _places(tester).entries) {
          final [x, y, w, h] = boxes[i++];
          // The button of the other language is as wide as its word.
          if (key == 'language_button') {
            expect(value.right, closeTo(size.width - x, 1.5));
            continue;
          }
          // The words are not as wide as the Arabic ones: the line begins
          // where the Arabic one ends.
          if (PasswordRule.values.any((rule) => rule.name == key)) {
            expect(value.top, closeTo(y, 1.5), reason: key);
            expect(value.height, closeTo(h, 1.5), reason: key);
            if (key == PasswordRule.length.name) {
              expect(value.left, closeTo(size.width - x - w, 1.5));
            }
            continue;
          }
          near(value, [size.width - x - w, y, w, h], key);
        }
      });
    }

    for (final (platform, size) in const [
      (mobile, Size(360, 640)),
      (desktop, Size(880, 600)),
    ]) {
      for (final language in ['ar', 'en']) {
        testWidgets('nothing overflows with large text on ${platform.name} '
            'in $language', (tester) async {
          final page = await pumpSignIn(
            tester,
            platform: platform,
            size: size,
            language: language,
            textScale: 2,
            apple: true,
            terms: true,
          );
          page.account.answer = SignInProblem.emailTaken;
          await _write(tester);
          await tester.ensureVisible(byName('main_button'));
          await tester.pump();
          await _press(tester);
          await tester.pump(const Duration(seconds: 1));
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('arriving', () {
    double shows(WidgetTester tester, Finder of) => tester
        .widget<Opacity>(
          find.ancestor(of: of, matching: find.byType(Opacity)).first,
        )
        .opacity;

    testWidgets('one thing after the other, and none takes a touch before', (
      tester,
    ) async {
      await pumpSignIn(tester, still: false);
      final email = inputOf('field_email');
      expect(shows(tester, email), 0);
      await tester.tap(email, warnIfMissed: false);
      await tester.tap(find.text(ar.accountGoSignIn), warnIfMissed: false);
      await tester.pump();
      expect(_focused(tester, 'field_email'), isFalse);

      await pumpFor(tester, 340);
      expect(shows(tester, email), greaterThan(0));
      expect(shows(tester, byName('google')), 0);
      expect(
        tester.widget<WelcomeTitle>(find.byType(WelcomeTitle)).shown,
        isTrue,
      );
      await pumpFor(tester, 1200);
      expect(shows(tester, byName('google')), 1);
      await tester.tap(email);
      await tester.pump();
      expect(_focused(tester, 'field_email'), isTrue);
    });

    testWidgets('after the plant, from Welcome', (tester) async {
      await pumpSignIn(tester, still: false, plant: plant);
      await pumpFor(tester, 1300);
      expect(shows(tester, byName('sentence')), 0);
      await pumpFor(tester, 1200);
      expect(shows(tester, byName('sentence')), 1);
    });

    testWidgets('all at once with less motion', (tester) async {
      final page = await pumpSignIn(tester);
      expect(shows(tester, byName('google')), 1);
      expect(tester.hasRunningAnimations, isFalse);
      await tester.tap(find.text(ar.accountGoSignIn));
      await tester.pumpAndSettle();
      expect(find.text(ar.signInText), findsOneWidget);
      expect(page.ins, 0);
      expect(tester.hasRunningAnimations, isFalse);
    });

    for (final (from, after) in [(false, 420), (true, 2280)]) {
      testWidgets('the computer gives the email the focus after $after', (
        tester,
      ) async {
        await pumpSignIn(
          tester,
          platform: desktop,
          still: false,
          plant: from ? plant : null,
        );
        await pumpFor(tester, after - 40);
        expect(_focused(tester, 'field_email'), isFalse);
        await pumpFor(tester, 60);
        expect(_focused(tester, 'field_email'), isTrue);
      });
    }

    testWidgets('at once with less motion', (tester) async {
      await pumpSignIn(tester, platform: desktop);
      expect(_focused(tester, 'field_email'), isTrue);
    });

    testWidgets('it leaves the focus where a person put it', (tester) async {
      await pumpSignIn(tester, platform: desktop, still: false);
      await pumpFor(tester, 380);
      _field(tester, 'field_password').focusNode!.requestFocus();
      await pumpFor(tester, 200);
      expect(_focused(tester, 'field_password'), isTrue);
    });

    testWidgets('a phone does not take the focus', (tester) async {
      await pumpSignIn(tester);
      await tester.pump(const Duration(seconds: 3));
      expect(_focused(tester, 'field_email'), isFalse);
      expect(_focused(tester, 'field_password'), isFalse);
    });
  });

  group('the form', () {
    testWidgets('tells a password manager what it holds', (tester) async {
      await pumpSignIn(tester);
      final email = _field(tester, 'field_email');
      expect(email.autofillHints, [AutofillHints.username]);
      expect(email.textInputAction, TextInputAction.next);
      expect(email.decoration!.hintText, ar.accountEmailHint);
      expect(_field(tester, 'field_password').autofillHints, [
        AutofillHints.newPassword,
      ]);
      expect(find.byType(AutofillGroup), findsOneWidget);
      expect(find.byType(NamaaPasswordRules), findsOneWidget);
    });

    testWidgets('says what is wrong on leaving a field only', (tester) async {
      await pumpSignIn(tester);
      await tester.enterText(inputOf('field_email'), 'nour');
      await tester.pump();
      expect(find.text(ar.accountEmailWrongForm), findsNothing);
      await tester.enterText(inputOf('field_password'), '123');
      await tester.pump();
      expect(find.text(ar.accountEmailWrongForm), findsOneWidget);
      expect(_missing(tester), isFalse);
      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pump();
      await tester.pump();
      expect(_missing(tester), isTrue);
    });

    testWidgets('an email that is taken leads to signing in', (tester) async {
      for (final (by, goes) in [(22.0, true), (-22.0, true), (30.0, false)]) {
        await tester.pumpWidget(const SizedBox());
        final page = await pumpSignIn(tester);
        page.account.answer = SignInProblem.emailTaken;
        await _write(tester);
        await _press(tester);
        expect(find.text(ar.accountEmailTaken), findsOneWidget);
        // It is 48 high, far more than its line.
        final link = find.widgetWithText(NamaaLink, ar.accountEmailTakenGo);
        final words = tester.getRect(link);
        expect(words.height, lessThan(30));
        expect(
          tester.getSemantics(find.text(ar.accountEmailTakenGo)).rect.height,
          48,
        );
        await tester.tapAt(words.center + Offset(0, by));
        await tester.pump();
        expect(
          find.text(ar.signInText),
          goes ? findsOneWidget : findsNothing,
          reason: '$by',
        );
      }
    });

    testWidgets('a password that leaked is refused', (tester) async {
      final page = await pumpSignIn(tester);
      page.account.answer = SignInProblem.leakedPassword;
      await _write(tester);
      await _press(tester);
      expect(find.text(ar.accountPasswordLeaked), findsOneWidget);
      expect(find.byType(NamaaPasswordRules), findsNothing);
      expect(_focused(tester, 'field_password'), isTrue);

      await tester.enterText(inputOf('field_password'), 'namaa#20266');
      await tester.pumpAndSettle();
      expect(find.text(ar.accountPasswordLeaked), findsNothing);
      expect(find.byType(NamaaPasswordRules), findsOneWidget);
    });

    testWidgets('a password that is too long is told', (tester) async {
      final page = await pumpSignIn(tester);
      page.account.answer = SignInProblem.longPassword;
      await _write(tester);
      await _press(tester);
      expect(find.text(ar.accountPasswordLong), findsOneWidget);
      expect(find.byType(NamaaPasswordRules), findsNothing);
      expect(_focused(tester, 'field_password'), isTrue);

      await tester.enterText(inputOf('field_password'), 'namaa#20266');
      await tester.pumpAndSettle();
      expect(find.text(ar.accountPasswordLong), findsNothing);
      expect(find.byType(NamaaPasswordRules), findsOneWidget);
    });

    testWidgets('leaving shows what is missing, and fixing it moves nothing '
        'under it', (tester) async {
      await pumpSignIn(tester);
      final field = _field(tester, 'field_password').focusNode!;
      List<bool> shown() => [
        for (final rule in PasswordRule.values)
          tester
                  .widget<AnimatedDefaultTextStyle>(
                    find.descendant(
                      of: find.byKey(ValueKey(rule)),
                      matching: find.byType(AnimatedDefaultTextStyle),
                    ),
                  )
                  .style
                  .color ==
              NamaaColors.of(tester.element(byName('main_button'))).danger,
      ];
      final under = rectOf(tester, 'main_button');
      Future<void> write(String text) async {
        await tester.enterText(inputOf('field_password'), text);
        await tester.pumpAndSettle();
        expect(rectOf(tester, 'main_button'), under);
      }

      Future<void> leave() async {
        field.unfocus();
        await tester.pumpAndSettle();
        expect(rectOf(tester, 'main_button'), under);
      }

      // Left empty, it says nothing.
      field.requestFocus();
      await tester.pump();
      await leave();
      expect(shown(), [false, false, false]);

      await write('abc1');
      expect(shown(), [false, false, false]);
      await leave();
      expect(shown(), [true, false, true]);
      await write('abcdefg1');
      expect(shown(), [false, false, true]);
      await write('abcdefg1#');
      expect(shown(), [false, false, false]);
      expect(_missing(tester), isFalse);
      // Deleting is not red until the field is left again.
      field.requestFocus();
      await tester.pump();
      await write('abc');
      expect(shown(), [false, false, false]);
      await leave();
      expect(shown(), [true, true, true]);
    });

    testWidgets('the button shows all that an empty password misses', (
      tester,
    ) async {
      await pumpSignIn(tester);
      await tester.enterText(inputOf('field_email'), 'nour@mail.com');
      await tester.pump();
      await _press(tester);
      expect(_missing(tester), isTrue);
    });

    testWidgets('the focus comes back after what was written, not over it', (
      tester,
    ) async {
      final page = await pumpSignIn(tester, platform: desktop);
      for (final (problem, name, length) in [
        (SignInProblem.emailTaken, 'field_email', 13),
        (SignInProblem.leakedPassword, 'field_password', 10),
      ]) {
        page.account.answer = problem;
        await _write(tester);
        await _press(tester);
        await tester.pump();
        expect(_focused(tester, name), isTrue);
        expect(
          _field(tester, name).controller!.selection,
          TextSelection.collapsed(offset: length),
        );
      }
    }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

    testWidgets('Enter goes to an empty password, or makes the account', (
      tester,
    ) async {
      final page = await pumpSignIn(tester, platform: desktop);
      page.account.answer = SignInProblem.offline;
      await tester.enterText(inputOf('field_email'), 'nour@mail.com');
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pump();
      expect(_focused(tester, 'field_password'), isTrue);
      expect(page.account.asked, 0);

      await tester.enterText(inputOf('field_password'), 'namaa#2026');
      _field(tester, 'field_email').focusNode!.requestFocus();
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pump();
      await tester.pump();
      expect(page.account.asked, 1);

      page.account.answer = null;
      _field(tester, 'field_password').focusNode!.requestFocus();
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      await tester.pump();
      expect(page.account.asked, 2);
      expect(find.byType(CodeBoxes), findsOneWidget);
    });

    testWidgets('Tab goes down the form, then to the language', (tester) async {
      await pumpSignIn(tester, platform: desktop);
      await _write(tester);
      _field(tester, 'field_email').focusNode!.requestFocus();
      await tester.pump();
      String where() {
        final context = FocusManager.instance.primaryFocus!.context!;
        var name = '?';
        context.visitAncestorElements((above) {
          final widget = above.widget;
          final key = widget.key;
          if (widget is NamaaFieldAction) name = 'eye';
          if (widget is NamaaLink) name = 'sign_in';
          if (key is ValueKey<String> && name == '?') name = key.value;
          return name == '?';
        });
        return name;
      }

      final order = [where()];
      for (var i = 0; i < 6; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        order.add(where());
      }
      expect(order, [
        'field_email',
        'field_password',
        'eye',
        'main_button',
        'google',
        'sign_in',
        'language_button',
      ]);
    });

    testWidgets('while it is busy nothing can be changed', (tester) async {
      final page = await pumpSignIn(tester);
      page.account.hold = Completer<void>();
      await _write(tester);
      await _press(tester);
      expect(find.text(ar.accountCreateBusy), findsOneWidget);
      expect(_focused(tester, 'field_password'), isFalse);
      expect(_field(tester, 'field_email').readOnly, isTrue);
      expect(_field(tester, 'field_password').readOnly, isTrue);
      await tester.tap(find.text(ar.accountGoSignIn));
      await tester.tap(byName('google'));
      await tester.tap(byName('main_button'));
      await tester.pump();
      expect(find.text(ar.signInText), findsNothing);
      expect(page.account.asked, 1);
      page.account.hold!.complete();
      await tester.pump();
    });

    testWidgets('a code that was sent ends the autofill, and goes on', (
      tester,
    ) async {
      final calls = <String>[];
      await pumpSignIn(tester);
      await _write(tester);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.textInput,
        (call) async => calls.add(call.method),
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.textInput,
          null,
        ),
      );
      await _press(tester);
      expect(find.byType(CodeBoxes), findsOneWidget);
      expect(calls, contains('TextInput.finishAutofillContext'));
    });

    for (final (problem, words) in [
      (SignInProblem.offline, ar.commonOffline),
      (SignInProblem.unexpected, ar.commonUnexpected),
    ]) {
      testWidgets('news of ${problem.name} is above the button', (
        tester,
      ) async {
        final page = await pumpSignIn(tester, platform: desktop);
        page.account.answer = problem;
        await _write(tester);
        await _press(tester);
        await tester.pump(const Duration(seconds: 1));
        final news = tester.getRect(find.byType(FormNews));
        final hint = _hint(tester);
        final said = tester.getRect(find.text(words));
        expect(said.top - hint.bottom, closeTo(12, 0.5));
        expect(
          rectOf(tester, 'main_button').top - news.bottom,
          closeTo(16, 0.5),
        );
      });
    }

    for (final (answer, direction, language) in [
      (SignInProblem.emailTaken, 1, 'ar'),
      (SignInProblem.emailTaken, -1, 'en'),
      (SignInProblem.offline, 1, 'en'),
    ]) {
      testWidgets('a refusal for ${answer.name} is felt, and pushes the plant '
          'in $language', (tester) async {
        final haptics = recordHaptics(tester);
        final page = await pumpSignIn(tester, still: false, language: language);
        page.account
          ..answer = answer
          ..hold = Completer<void>();
        await pumpFor(tester, 3000);
        await _write(tester);
        await _press(tester);
        await pumpFor(tester, 4000);
        final before = motionOf(tester).pose.lean;
        haptics.clear();
        page.account.hold!.complete();
        await pumpFor(tester, 160);
        expect(haptics, ['errorNotification']);
        expect(
          (motionOf(tester).pose.lean - before) * direction,
          greaterThan(3),
        );
        expect(
          _focused(tester, 'field_email'),
          answer == SignInProblem.emailTaken,
        );
      });
    }
  });

  group('the plant', () {
    testWidgets('grows with what is written, and a complete password is felt', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      await pumpSignIn(tester);
      double growth() =>
          tester.widget<PottedPlant>(find.byType(PottedPlant)).growth;
      expect(growth(), 0.26);
      await tester.enterText(inputOf('field_password'), '12345678');
      await tester.pump();
      expect(haptics, isEmpty);
      await tester.enterText(inputOf('field_password'), '12345678#');
      await tester.pump();
      expect(haptics, ['selectionClick']);
      await tester.enterText(inputOf('field_password'), '12345678#0');
      await tester.pump();
      expect(haptics, ['selectionClick']);
      await tester.enterText(inputOf('field_email'), 'nour@mail.com');
      await tester.pump();
      expect(growth(), 1);
    });

    testWidgets('a press pushes it away from the finger', (tester) async {
      final haptics = recordHaptics(tester);
      await pumpSignIn(tester, still: false);
      await pumpFor(tester, 5000);
      final box = rectOf(tester, 'plant_box');
      for (final (x, direction) in [(-30.0, 1), (30.0, -1)]) {
        final before = motionOf(tester).pose.lean;
        await tester.tapAt(box.center + Offset(x, 0));
        await pumpFor(tester, 140);
        expect(
          (motionOf(tester).pose.lean - before) * direction,
          greaterThan(3),
        );
        await pumpFor(tester, 4000);
      }
      expect(haptics, contains('selectionClick'));
      // It is not there for a screen reader.
      expect(
        tester
            .widget<GestureDetector>(byName('plant_box'))
            .excludeFromSemantics,
        isTrue,
      );
    });

    testWidgets('a letter of the password stirs it', (tester) async {
      await pumpSignIn(tester, still: false);
      await pumpFor(tester, 5000);
      final big = motionOf(tester).pose.big;
      await tester.enterText(inputOf('field_password'), '1');
      await pumpFor(tester, 80);
      expect(motionOf(tester).pose.big, greaterThan(big + 1));
    });

    testWidgets('leans to the mouse, anywhere on the page', (tester) async {
      await pumpSignIn(tester, platform: desktop, still: false);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: const Offset(1, 400));
      await mouse.moveTo(const Offset(1275, 700));
      expect(motionOf(tester).wants, 9);
      await mouse.moveTo(const Offset(384.7, 400));
      expect(motionOf(tester).wants, closeTo((384.7 - 266.7) / 1280 * 22, 0.1));
      await mouse.moveTo(const Offset(-10, -10));
      expect(motionOf(tester).wants, 0);
    });
  });

  group('with the keyboard', () {
    Future<void> open(WidgetTester tester) async {
      tester.view.viewInsets = const FakeViewPadding(bottom: 336);
      await tester.pump();
    }

    for (final size in const [Size(390, 844), Size(360, 640)]) {
      testWidgets('the field and the button stay at ${size.width.toInt()}', (
        tester,
      ) async {
        await pumpSignIn(tester, size: size);
        _field(tester, 'field_password').focusNode!.requestFocus();
        await open(tester);
        await tester.pump();
        await tester.pump();
        final sight = size.height - 336;
        final field = _box(tester, 'field_password');
        expect(field.top, greaterThanOrEqualTo(0));
        expect(field.bottom, lessThanOrEqualTo(sight));
        expect(
          rectOf(tester, 'main_button').bottom,
          lessThanOrEqualTo(sight + 0.5),
        );
        expect(find.text(ar.accountCreateText), findsNothing);
        expect(byName('or_line'), findsNothing);
        expect(byName('google'), findsNothing);
        expect(byName('bottom_line'), findsNothing);
        expect(
          tester.widget<WelcomeTitle>(find.byType(WelcomeTitle)).style.fontSize,
          NamaaText.title2.fontSize,
        );
        expect(tester.getSize(byName('plant_box')), const Size(48, 48));
      });
    }

    bool read(WidgetTester tester) =>
        find.semantics.byLabel(ar.welcomeLanguageSwitch).evaluate().isNotEmpty;

    Finder pressed() => byName('language_button').hitTestable();

    testWidgets('on a short phone the language leaves, and comes back', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final page = await pumpSignIn(tester, size: const Size(375, 667));
      expect(pressed(), findsOneWidget);
      expect(read(tester), isTrue);

      await open(tester);
      await tester.pump();
      expect(pressed(), findsNothing);
      expect(read(tester), isFalse);
      expect(
        tester
            .widgetList<ExcludeFocus>(
              find.ancestor(
                of: byName('language_button'),
                matching: find.byType(ExcludeFocus),
              ),
            )
            .any((above) => above.excluding),
        isTrue,
      );
      expect(
        tester
            .widgetList<Opacity>(
              find.ancestor(
                of: byName('language_button'),
                matching: find.byType(Opacity),
              ),
            )
            .any((above) => above.opacity == 0),
        isTrue,
      );

      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pump();
      await tester.pump();
      expect(read(tester), isTrue);
      await tester.tap(byName('language_button'));
      await tester.pump();
      expect(page.settings.state.language, 'en');
      semantics.dispose();
    });

    testWidgets('on a tall phone the language stays', (tester) async {
      await pumpSignIn(tester, size: const Size(390, 844));
      await open(tester);
      await tester.pump();
      expect(pressed(), findsOneWidget);
    });

    testWidgets('the plant follows the scroll, the language does not', (
      tester,
    ) async {
      await pumpSignIn(tester, size: const Size(360, 640));
      await open(tester);
      await tester.pump();
      await tester.pump();
      double plantTop() =>
          tester.widget<PottedPlant>(find.byType(PottedPlant)).box.top;
      final scroll = tester
          .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
          .controller!;
      expect(scroll.offset, greaterThan(0));
      expect(plantTop(), closeTo(12 - scroll.offset, 0.1));
      expect(rectOf(tester, 'language_button').top, 12);
    });

    testWidgets('the change takes its time, and nothing overlaps', (
      tester,
    ) async {
      await pumpSignIn(tester, still: false);
      await pumpFor(tester, 2000);
      Rect plant() => tester.widget<PottedPlant>(find.byType(PottedPlant)).box;
      Future<void> watch(bool growing) async {
        final sides = <double>[plant().width];
        for (var i = 0; i < 24; i++) {
          await tester.pump(const Duration(milliseconds: 20));
          // The page has scrolled after the frame: the plant follows in one.
          await tester.pump();
          sides.add(plant().width);
          expect(
            plant().bottom,
            lessThanOrEqualTo(rectOf(tester, 'title').top + 0.5),
          );
        }
        expect(sides.toSet().length, greaterThan(8));
        for (var i = 1; i < sides.length; i++) {
          expect(
            sides[i],
            growing
                ? greaterThanOrEqualTo(sides[i - 1])
                : lessThanOrEqualTo(sides[i - 1]),
          );
        }
      }

      await open(tester);
      await watch(false);
      expect(plant().width, 48);
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pump();
      await watch(true);
      expect(plant().width, 164);
      expect(rectOf(tester, 'title').top, closeTo(220, 0.5));
    });
  });

  group('the other ways', () {
    testWidgets('Google alone has the whole width and its words', (
      tester,
    ) async {
      await pumpSignIn(tester);
      expect(byName('apple'), findsNothing);
      expect(rectOf(tester, 'google').width, 342);
      // Written twice: the second waits unseen for the loader.
      expect(find.text(ar.accountGoogle), findsNWidgets(2));
      expect(find.text(ar.accountOr), findsOneWidget);
    });

    testWidgets('an iPhone shows both as marks, with their names read', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpSignIn(tester, apple: true);
      near(rectOf(tester, 'google'), [199, 668, 167, 56], 'google');
      near(rectOf(tester, 'apple'), [24, 668, 167, 56], 'apple');
      expect(find.text(ar.accountGoogle), findsNothing);
      expect(find.bySemanticsLabel(ar.accountGoogle), findsOneWidget);
      expect(find.bySemanticsLabel(ar.accountApple), findsOneWidget);
      expect(find.text(ar.accountOrWith), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('a Mac shows both with their words', (tester) async {
      await pumpSignIn(tester, platform: TargetPlatform.macOS, apple: true);
      near(rectOf(tester, 'google'), [910.7, 574, 256, 56], 'google');
      near(rectOf(tester, 'apple'), [646.7, 574, 256, 56], 'apple');
      expect(find.text(ar.accountApple), findsOneWidget);
      expect(find.text(ar.accountOr), findsOneWidget);
    });

    for (final platform in [TargetPlatform.android, desktop]) {
      testWidgets('${platform.name} never shows Apple', (tester) async {
        await pumpSignIn(tester, platform: platform, apple: true);
        expect(byName('apple'), findsNothing);
      });
    }

    testWidgets('a narrow window writes them smaller', (tester) async {
      await pumpSignIn(tester, platform: desktop, size: const Size(880, 600));
      final words = tester.widget<NamaaButton>(byName('google')).style.text!;
      expect(words.fontSize, 14);
    });
  });

  testWidgets('the line of the terms comes when asked for', (tester) async {
    await pumpSignIn(tester);
    expect(byName('terms'), findsNothing);
    final plant = rectOf(tester, 'plant_box').height;
    await pumpSignIn(tester, terms: true);
    expect(byName('terms'), findsOneWidget);
    expect(find.text(ar.accountTerms), findsOneWidget);
    expect(find.text(ar.accountPrivacy), findsOneWidget);
    expect(
      rectOf(tester, 'terms').top - rectOf(tester, 'main_button').bottom,
      closeTo(12, 0.5),
    );
    expect(rectOf(tester, 'plant_box').height, plant - 40);
  });

  testWidgets('its words are in English too', (tester) async {
    await pumpSignIn(tester, language: 'en');
    expect(find.text(en.accountHaveOne), findsOneWidget);
    expect(find.text(en.accountCreateButton), findsOneWidget);
  });

  testWidgets('a phone stays upright while the page lives', (tester) async {
    final asked = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemChrome.setPreferredOrientations') {
          asked.add(call.arguments);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pumpSignIn(tester);
    expect(asked, [
      ['DeviceOrientation.portraitUp'],
    ]);
    await tester.pumpWidget(const SizedBox());
    expect(asked.last, isEmpty);
  });

  testWidgets('Back on Android closes the app', (tester) async {
    var closed = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') closed++;
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final router = await pumpApp(tester);
    await finishLaunch(tester);
    router.go(NamaaRoutes.signIn);
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(closed, 1);
    expect(placeOf(router), NamaaRoutes.signIn);
  });
}
