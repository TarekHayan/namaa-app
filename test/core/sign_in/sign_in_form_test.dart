import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/widgets/namaa_field.dart';
import 'package:namaa/app/widgets/namaa_link.dart';
import 'package:namaa/app/widgets/namaa_plant.dart';
import 'package:namaa/app/widgets/namaa_password_rules.dart';
import 'package:namaa/core/sign_in/pieces/code_boxes.dart';
import 'package:namaa/core/sign_in/potted_plant.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/account/sent_codes.dart';
import 'package:namaa/foundation/account/sign_in_problem.dart';
import 'package:namaa/l10n/namaa_strings_ar.dart';
import 'package:namaa/l10n/namaa_strings_en.dart';

import '../../support/app_host.dart';
import '../../support/namaa_host.dart';
import '../../support/real_fonts.dart';
import 'sign_in_host.dart';

/// Opens the page where someone signed out before.
Future<SignInHost> _open(
  WidgetTester tester, {
  TargetPlatform platform = mobile,
  Size? size,
  String language = 'ar',
  double textScale = 1,
  bool still = true,
}) => pumpSignIn(
  tester,
  platform: platform,
  size: size,
  language: language,
  textScale: textScale,
  still: still,
  signedInBefore: true,
);

TextField _field(WidgetTester tester, String field) =>
    tester.widget(inputOf(field));
bool _focused(WidgetTester tester, String field) =>
    _field(tester, field).focusNode!.hasFocus;
String _written(WidgetTester tester, String field) =>
    _field(tester, field).controller!.text;

Future<void> _write(
  WidgetTester tester, [
  String email = 'nour@mail.com',
  String password = 'namaa2026',
]) async {
  await tester.enterText(inputOf('field_email'), email);
  await tester.enterText(inputOf('field_password'), password);
  await tester.pump();
}

Future<void> _press(WidgetTester tester) async {
  await tester.ensureVisible(byName('main_button'));
  await tester.pump();
  await tester.tap(byName('main_button'));
  await tester.pump();
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, String words) async {
  await tester.tap(find.widgetWithText(NamaaLink, words));
  await tester.pump();
  await tester.pump();
}

PottedPlant _plant(WidgetTester tester) =>
    tester.widget(find.byType(PottedPlant));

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

/// From `layout.json` of the approved design, in Arabic. Google is alone here,
/// so it has the width of the form.
const _layout = [
  (
    mobile,
    Size(390, 844),
    [
      [118.0, 56.0, 154.0, 154.0],
      [24.0, 210.0, 342.0, 40.0],
      [24.0, 254.0, 342.0, 28.0],
      [24.0, 306.0, 342.0, 88.0],
      [24.0, 410.0, 342.0, 88.0],
      [24.0, 502.0, 342.0, 22.0],
      [48.0, 502.0, 98.1, 22.0],
      [24.0, 548.0, 342.0, 56.0],
      [24.0, 620.0, 342.0, 22.0],
      [24.0, 658.0, 342.0, 56.0],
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
      [24.0, 352.0, 312.0, 22.0],
      [48.0, 352.0, 98.1, 22.0],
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
      [24.0, 520.0, 382.0, 22.0],
      [48.0, 520.0, 98.1, 22.0],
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
      [646.7, 418.0, 520.0, 22.0],
      [670.7, 418.0, 98.1, 22.0],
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
      [1060.0, 497.0, 600.0, 22.0],
      [1088.0, 497.0, 98.1, 22.0],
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
      [406.7, 311.0, 433.3, 22.0],
      [430.7, 311.0, 98.1, 22.0],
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
  'sentence': rectOf(tester, 'sentence'),
  'field_email': _box(tester, 'field_email'),
  'field_password': _box(tester, 'field_password'),
  'hint_line': _hint(tester),
  'forgot_link': rectOf(tester, 'forgot_link'),
  'main_button': rectOf(tester, 'main_button'),
  'or_line': rectOf(tester, 'or_line'),
  'google': rectOf(tester, 'google'),
  'bottom_line': rectOf(tester, 'bottom_line'),
  'language_button': rectOf(tester, 'language_button'),
};

/// Counts the times that Android is asked to close the app.
List<String> _closes(WidgetTester tester) {
  final closes = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'SystemNavigator.pop') closes.add(call.method);
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return closes;
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pump();
  await tester.pump();
}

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

  group('the screen that comes first', () {
    testWidgets('is signing in where someone signed out', (tester) async {
      await _open(tester);
      expect(find.text(ar.signInText), findsOneWidget);
      expect(find.text(ar.signInNoAccount), findsOneWidget);
    });

    testWidgets('is creating an account on a new device', (tester) async {
      await pumpSignIn(tester);
      expect(find.text(ar.accountCreateText), findsOneWidget);
    });

    testWidgets('is creating an account after Welcome', (tester) async {
      await pumpSignIn(tester, signedInBefore: true, plant: plant);
      expect(find.text(ar.accountCreateText), findsOneWidget);
    });
  });

  group('everything is where the design says', () {
    for (final (platform, size, boxes) in _layout) {
      testWidgets('at ${size.width.toInt()} by ${size.height.toInt()}', (
        tester,
      ) async {
        await _open(tester, platform: platform, size: size);
        await _write(tester);
        await tester.pump(const Duration(seconds: 1));
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump();
        var i = 0;
        for (final MapEntry(:key, :value) in _places(tester).entries) {
          final box = [...boxes[i++]];
          // As wide as its word, which is Welcome's button.
          if (key == 'language_button') box[2] += 6.9;
          near(value, box, key);
        }
        expect(tester.takeException(), isNull);
      });
    }

    for (final (platform, size, boxes) in [_layout[0], _layout[3]]) {
      testWidgets('mirrored in English on ${platform.name}', (tester) async {
        await _open(tester, platform: platform, size: size, language: 'en');
        var i = 0;
        for (final MapEntry(:key, :value) in _places(tester).entries) {
          final [x, y, w, h] = boxes[i++];
          // These are as wide as their words.
          if (key == 'language_button' || key == 'forgot_link') {
            expect(value.right, closeTo(size.width - x, 1.5), reason: key);
            expect(value.top, closeTo(y, 1.5), reason: key);
            continue;
          }
          near(value, [size.width - x - w, y, w, h], key);
        }
        expect(find.text(en.signInForgot), findsOneWidget);
      });
    }

    for (final (platform, size) in const [
      (mobile, Size(360, 640)),
      (desktop, Size(880, 600)),
    ]) {
      for (final language in ['ar', 'en']) {
        testWidgets('nothing overflows with large text on ${platform.name} '
            'in $language', (tester) async {
          final page = await _open(
            tester,
            platform: platform,
            size: size,
            language: language,
            textScale: 2,
          );
          page.account.signInAnswer = SignInProblem.wrong;
          await _write(tester, 'nour', '');
          await _press(tester);
          await _write(tester);
          await tester.testTextInput.receiveAction(TextInputAction.done);
          await tester.pump(const Duration(seconds: 1));
          expect(page.account.entered, hasLength(1));
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('the form', () {
    testWidgets('tells a password manager what it holds', (tester) async {
      await _open(tester);
      expect(_field(tester, 'field_email').autofillHints, [
        AutofillHints.username,
      ]);
      expect(_field(tester, 'field_password').autofillHints, [
        AutofillHints.password,
      ]);
      expect(find.byType(AutofillGroup), findsOneWidget);
      expect(find.byType(NamaaPasswordRules), findsNothing);
    });

    testWidgets('says a malformed email on leaving, never an empty password', (
      tester,
    ) async {
      await _open(tester);
      _field(tester, 'field_password').focusNode!.requestFocus();
      await tester.pump();
      await tester.enterText(inputOf('field_email'), 'nour');
      await tester.pump();
      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pump();
      await tester.pump();
      expect(find.text(ar.accountEmailWrongForm), findsOneWidget);
      expect(find.text(ar.signInPasswordEmpty), findsNothing);
    });

    testWidgets('pressing checks both, and the first gets the focus', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      final page = await _open(tester, platform: mobile);
      await _press(tester);
      await tester.pump();
      expect(find.text(ar.accountEmailWrongForm), findsOneWidget);
      expect(find.text(ar.signInPasswordEmpty), findsOneWidget);
      expect(_focused(tester, 'field_email'), isTrue);
      expect(haptics, ['errorNotification']);

      await tester.enterText(inputOf('field_email'), 'nour@mail.com');
      await _press(tester);
      await tester.pump();
      expect(_focused(tester, 'field_password'), isTrue);
      expect(page.account.entered, isEmpty);
    });

    testWidgets('a wrong password is told, and then all of it is selected', (
      tester,
    ) async {
      final page = await _open(tester, platform: desktop, still: false);
      await pumpFor(tester, 2000);
      page.account.signInAnswer = SignInProblem.wrong;
      await _write(tester, 'nour@mail.com', 'not this one');
      await _press(tester);
      expect(find.text(ar.signInWrong), findsOneWidget);
      await pumpFor(tester, 160);
      expect(_focused(tester, 'field_password'), isFalse);
      await pumpFor(tester, 80);
      expect(_focused(tester, 'field_password'), isTrue);
      expect(
        _field(tester, 'field_password').controller!.selection,
        const TextSelection(baseOffset: 0, extentOffset: 12),
      );
      expect(_written(tester, 'field_email'), 'nour@mail.com');
    }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

    testWidgets('at once with less motion', (tester) async {
      final page = await _open(tester, platform: desktop);
      page.account.signInAnswer = SignInProblem.wrong;
      await _write(tester);
      await _press(tester);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();
      expect(_focused(tester, 'field_password'), isTrue);
    });

    for (final (problem, words) in [
      (SignInProblem.offline, ar.commonOffline),
      (SignInProblem.tooMany, ar.commonTooMany),
      (SignInProblem.unexpected, ar.commonUnexpected),
    ]) {
      testWidgets('news of ${problem.name} keeps what was written', (
        tester,
      ) async {
        final page = await _open(tester);
        page.account.signInAnswer = problem;
        await _write(tester);
        await _press(tester);
        await tester.pump(const Duration(seconds: 1));
        expect(find.text(words), findsOneWidget);
        expect(_written(tester, 'field_password'), 'namaa2026');
      });
    }

    testWidgets('Enter goes to an empty password, or lets in', (tester) async {
      final page = await _open(tester, platform: desktop);
      page.account.signInAnswer = SignInProblem.offline;
      await tester.enterText(inputOf('field_email'), 'nour@mail.com');
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pump();
      expect(_focused(tester, 'field_password'), isTrue);
      expect(page.account.entered, isEmpty);

      await tester.enterText(inputOf('field_password'), '1');
      _field(tester, 'field_email').focusNode!.requestFocus();
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pump();
      await tester.pump();
      expect(page.account.entered, hasLength(1));

      _field(tester, 'field_password').focusNode!.requestFocus();
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      await tester.pump();
      expect(page.account.entered, hasLength(2));
    });

    testWidgets('while it is busy nothing can be changed or pressed', (
      tester,
    ) async {
      final page = await _open(tester);
      page.account.signInHold = Completer<void>();
      await _write(tester);
      await _press(tester);
      expect(find.text(ar.signInBusy), findsOneWidget);
      expect(_field(tester, 'field_email').readOnly, isTrue);
      expect(_field(tester, 'field_password').readOnly, isTrue);
      await tester.tap(byName('main_button'));
      await tester.tap(byName('forgot_link'));
      await tester.tap(find.text(ar.signInGoCreate));
      await tester.pump();
      expect(page.account.entered, hasLength(1));
      expect(find.text(ar.signInText), findsOneWidget);
      page.account.signInHold!.complete();
      await tester.pump();
    });

    testWidgets('success is felt, ends the autofill, and waits 420', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      final page = await _open(tester, still: false);
      page.account.opens = true;
      await pumpFor(tester, 2000);
      await _write(tester);
      final calls = <String>[];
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
      haptics.clear();
      await tester.tap(byName('main_button'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
      expect(page.account.state, isA<SignedIn>());
      expect(calls, contains('TextInput.finishAutofillContext'));
      expect(haptics, contains('successNotification'));
      expect(motionOf(tester).ring, isNotNull);
      await pumpFor(tester, 380);
      expect(page.ins, 0);
      await pumpFor(tester, 60);
      expect(page.ins, 1);
    });

    testWidgets('success ends at once with less motion', (tester) async {
      final page = await _open(tester);
      await _write(tester);
      await _press(tester);
      expect(page.ins, 1);
    });

    testWidgets('the page waits for the data of the account', (tester) async {
      final page = await _open(tester);
      await _write(tester);
      page.account.signInHold = Completer<void>();
      await _press(tester);
      page.account.now(GettingReady(SomeAccount()));
      page.account.signInHold!.complete();
      await tester.pump();
      await tester.pump();
      expect(page.ins, 0);
      expect(find.text(ar.readyTitle), findsOneWidget);
      expect(tester.takeException(), isNull);

      page.account.now(SignedIn(SomeAccount()));
      await tester.pump();
      await tester.pump();
      expect(page.ins, 1);
    });

    testWidgets('an account that opens by another way ends it at once', (
      tester,
    ) async {
      final page = await _open(tester, still: false);
      page.account.now(SignedIn(SomeAccount()));
      await tester.pump();
      await tester.pump();
      expect(page.ins, 1);
    });
  });

  group('an email that was never confirmed', () {
    testWidgets('gets a code with its own words, and comes back', (
      tester,
    ) async {
      final page = await _open(tester);
      page.account.signInAnswer = SignInProblem.notConfirmed;
      await _write(tester);
      await _press(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(page.account.sent, [(CodeKind.confirm, 'nour@mail.com')]);
      expect(find.byType(CodeBoxes), findsOneWidget);
      expect(find.text(ar.codeTextConfirm), findsOneWidget);
      expect(find.text(ar.codeTextCreate), findsNothing);

      await _tap(tester, ar.codeChangeEmail);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(ar.signInText), findsOneWidget);
      expect(_written(tester, 'field_email'), 'nour@mail.com');
      expect(_written(tester, 'field_password'), 'namaa2026');
    });

    testWidgets('Esc goes back on the computer', (tester) async {
      final page = await _open(tester, platform: desktop);
      page.account.signInAnswer = SignInProblem.notConfirmed;
      await _write(tester);
      await _press(tester);
      await tester.pump(const Duration(seconds: 1));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.text(ar.signInText), findsOneWidget);
    });

    testWidgets('a code that was not sent is told here', (tester) async {
      final page = await _open(tester);
      page.account
        ..signInAnswer = SignInProblem.notConfirmed
        ..sendAnswer = SignInProblem.offline;
      await _write(tester);
      await _press(tester);
      expect(find.byType(CodeBoxes), findsNothing);
      expect(find.text(ar.commonOffline), findsOneWidget);
    });
  });

  group('between the two screens', () {
    Future<void> toSignIn(WidgetTester tester) =>
        _tap(tester, ar.accountGoSignIn);

    testWidgets('the email goes along, and the password never', (tester) async {
      await pumpSignIn(tester);
      await _write(tester);
      await toSignIn(tester);
      expect(_written(tester, 'field_email'), 'nour@mail.com');
      expect(_written(tester, 'field_password'), '');
      await tester.enterText(inputOf('field_password'), 'another');
      await tester.pump();
      await _tap(tester, ar.signInGoCreate);
      expect(_written(tester, 'field_email'), 'nour@mail.com');
      expect(_written(tester, 'field_password'), '');
    });

    testWidgets('the screen that leaves does not change', (tester) async {
      await _open(tester, still: false);
      await pumpFor(tester, 2000);
      await _write(tester);
      await tester.tap(find.widgetWithText(NamaaLink, ar.signInGoCreate));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final fields = tester.widgetList<TextField>(inputOf('field_password'));
      expect(fields.map((field) => field.controller!.text), ['namaa2026', '']);
      await pumpFor(tester, 2000);
    });

    testWidgets('a malformed email says so at once', (tester) async {
      await pumpSignIn(tester);
      await tester.enterText(inputOf('field_email'), 'nour');
      await tester.pump();
      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pump();
      await toSignIn(tester);
      expect(find.text(ar.accountEmailWrongForm), findsOneWidget);
      expect(_written(tester, 'field_email'), 'nour');
    });

    for (final (platform, email, focused) in [
      (mobile, '', null),
      (mobile, 'nour', 'field_email'),
      (mobile, 'nour@mail.com', 'field_password'),
      (desktop, '', 'field_email'),
      (desktop, 'nour', 'field_email'),
      (desktop, 'nour@mail.com', 'field_password'),
    ]) {
      testWidgets('after 420 the focus of ${platform.name} with "$email"', (
        tester,
      ) async {
        await pumpSignIn(tester, platform: platform, still: false);
        await pumpFor(tester, 2000);
        await tester.enterText(inputOf('field_email'), email);
        await tester.pump();
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump();
        await toSignIn(tester);
        await pumpFor(tester, 380);
        for (final name in ['field_email', 'field_password']) {
          expect(_focused(tester, name), isFalse, reason: name);
        }
        await pumpFor(tester, 80);
        for (final name in ['field_email', 'field_password']) {
          expect(_focused(tester, name), name == focused, reason: name);
        }
        if (focused == 'field_email') {
          expect(
            _field(tester, 'field_email').controller!.selection,
            TextSelection.collapsed(offset: email.length),
          );
        }
      });
    }

    testWidgets('the focus moves at once with less motion', (tester) async {
      await pumpSignIn(tester, platform: desktop);
      await toSignIn(tester);
      await tester.pump();
      expect(_focused(tester, 'field_email'), isTrue);
    });
  });

  group('the plant that sleeps', () {
    testWidgets('wakes once with what is written, and is felt', (tester) async {
      final haptics = recordHaptics(tester);
      await _open(tester, still: false);
      expect(_plant(tester).growth, 1);
      expect(_plant(tester).sleep, 1);
      await pumpFor(tester, 100);
      // It starts asleep.
      expect(motionOf(tester).pose.small, greaterThan(45));
      await pumpFor(tester, 2000);
      await tester.enterText(inputOf('field_email'), 'no');
      await tester.pump();
      expect(_plant(tester).sleep, closeTo(0.6, 1e-9));
      expect(haptics, isEmpty);
      await tester.enterText(inputOf('field_email'), 'nour@');
      await tester.pump();
      expect(_plant(tester).sleep, 0);
      expect(haptics, ['selectionClick']);
      await tester.enterText(inputOf('field_email'), '');
      await tester.enterText(inputOf('field_email'), 'nour@mail.com');
      await tester.pump();
      expect(_plant(tester).sleep, 0);
      expect(haptics, ['selectionClick']);
      await pumpFor(tester, 4000);
      expect(motionOf(tester).pose.small.abs(), lessThan(10));
    });

    testWidgets('a password manager wakes it too', (tester) async {
      await _open(tester);
      tester
          .state<EditableTextState>(find.byType(EditableText).at(1))
          .autofill(const TextEditingValue(text: 'namaa2026'));
      await tester.pump();
      expect(_plant(tester).sleep, 0);
    });

    testWidgets('is awake when the link leads here', (tester) async {
      await pumpSignIn(tester);
      await _tap(tester, ar.accountGoSignIn);
      expect(_plant(tester).sleep, 0);
    });

    testWidgets('only changes its pose with less motion', (tester) async {
      await _open(tester);
      final asleep = motionOf(tester).pose.small;
      expect(asleep, greaterThan(45));
      await tester.pump(const Duration(seconds: 2));
      expect(motionOf(tester).pose.small, asleep);
      expect(tester.hasRunningAnimations, isFalse);
      await _write(tester);
      expect(motionOf(tester).pose.small, 0);
    });
  });

  group('Back on Android', () {
    const android = TargetPlatform.android;

    testWidgets('closes the app from the first screen', (tester) async {
      for (final signedInBefore in [true, false]) {
        await tester.pumpWidget(const SizedBox());
        final closes = _closes(tester);
        await pumpSignIn(
          tester,
          platform: android,
          signedInBefore: signedInBefore,
        );
        await _back(tester);
        expect(closes, hasLength(1), reason: '$signedInBefore');
      }
    });

    testWidgets('returns to creating an account, with the email', (
      tester,
    ) async {
      final closes = _closes(tester);
      await pumpSignIn(tester, platform: android);
      await _write(tester);
      await _tap(tester, ar.accountGoSignIn);
      await _back(tester);
      expect(find.text(ar.accountCreateText), findsOneWidget);
      expect(_written(tester, 'field_email'), 'nour@mail.com');
      expect(_written(tester, 'field_password'), '');
      expect(closes, isEmpty);
      await _back(tester);
      expect(closes, hasLength(1));
    });

    testWidgets('closes the app after moving to create from the first screen', (
      tester,
    ) async {
      final closes = _closes(tester);
      await _open(tester, platform: android);
      await _tap(tester, ar.signInGoCreate);
      await _back(tester);
      expect(closes, hasLength(1));
    });

    testWidgets('returns from the code to signing in', (tester) async {
      final closes = _closes(tester);
      final page = await _open(tester, platform: android);
      page.account.signInAnswer = SignInProblem.notConfirmed;
      await _write(tester);
      await _press(tester);
      await tester.pump(const Duration(seconds: 1));
      await _back(tester);
      expect(find.text(ar.signInText), findsOneWidget);
      expect(closes, isEmpty);
    });

    testWidgets('does nothing while busy or while a code is held', (
      tester,
    ) async {
      final closes = _closes(tester);
      final page = await _open(tester, platform: android);
      page.account.signInHold = Completer<void>();
      await _write(tester);
      await _press(tester);
      await _back(tester);
      expect(closes, isEmpty);
      expect(find.text(ar.signInText), findsOneWidget);

      page.account
        ..signInAnswer = SignInProblem.notConfirmed
        ..codeHold = Completer<void>()
        ..signInHold!.complete();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.enterText(byName('field_code'), '123456');
      await tester.pump();
      await _back(tester);
      expect(find.byType(CodeBoxes), findsOneWidget);
      expect(closes, isEmpty);
      page.account.codeHold!.complete();
      await tester.pump();
    });
  });
}
