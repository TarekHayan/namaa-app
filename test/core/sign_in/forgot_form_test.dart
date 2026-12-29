import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/widgets/namaa_link.dart';
import 'package:namaa/foundation/account/sent_codes.dart';
import 'package:namaa/foundation/account/sign_in_problem.dart';
import 'package:namaa/l10n/namaa_strings_ar.dart';
import 'package:namaa/l10n/namaa_strings_en.dart';

import '../../support/namaa_host.dart';
import '../../support/real_fonts.dart';
import 'sign_in_host.dart';

/// Opens the page where someone signed out, and goes to the forgotten password.
Future<SignInHost> _open(
  WidgetTester tester, {
  TargetPlatform platform = mobile,
  Size? size,
  String language = 'ar',
  double textScale = 1,
  bool still = true,
  String email = '',
}) async {
  final page = await pumpSignIn(
    tester,
    platform: platform,
    size: size,
    language: language,
    textScale: textScale,
    still: still,
    signedInBefore: true,
  );
  if (!still) await pumpFor(tester, 2000);
  if (email.isNotEmpty) {
    await tester.enterText(inputOf('field_email'), email);
    await tester.pump();
  }
  await toForgot(tester);
  if (!still) await pumpFor(tester, 2000);
  await tester.pump(const Duration(milliseconds: 1));
  return page;
}

TextField _field(WidgetTester tester) => tester.widget(inputOf('field_email'));
bool _focused(WidgetTester tester) => _field(tester).focusNode!.hasFocus;
String _written(WidgetTester tester) => _field(tester).controller!.text;

/// From `layout.json`: the plant, the title, the sentence, the field, the
/// button, the last line and the language.
const _layout = [
  (
    mobile,
    Size(390, 844),
    [
      [109.0, 56.0, 172.0, 172.0],
      [24.0, 228.0, 342.0, 40.0],
      [24.0, 272.0, 342.0, 28.0],
      [24.0, 324.0, 342.0, 88.0],
      [24.0, 436.0, 342.0, 56.0],
      [24.0, 780.0, 342.0, 48.0],
      [24.0, 12.0, 112.0, 48.0],
    ],
  ),
  (
    mobile,
    Size(360, 640),
    [
      [110.0, 56.0, 140.0, 140.0],
      [24.0, 196.0, 312.0, 40.0],
      [24.0, 240.0, 312.0, 28.0],
      [24.0, 292.0, 312.0, 88.0],
      [24.0, 404.0, 312.0, 56.0],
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
      [24.0, 436.0, 382.0, 56.0],
      [24.0, 868.0, 382.0, 48.0],
      [24.0, 12.0, 112.0, 48.0],
    ],
  ),
  (
    desktop,
    Size(1280, 800),
    [
      [106.7, 240.0, 320.0, 320.0],
      [646.7, 260.0, 520.0, 58.0],
      [646.7, 322.0, 520.0, 30.0],
      [646.7, 384.0, 520.0, 60.0],
      [646.7, 468.0, 520.0, 56.0],
      [646.7, 540.0, 520.0, 40.0],
      [24.0, 16.0, 102.0, 36.0],
    ],
  ),
  (
    desktop,
    Size(1920, 936),
    [
      [200.0, 268.0, 400.0, 400.0],
      [1060.0, 309.0, 600.0, 68.0],
      [1060.0, 381.0, 600.0, 34.0],
      [1060.0, 455.0, 600.0, 68.0],
      [1060.0, 547.0, 600.0, 64.0],
      [1060.0, 627.0, 600.0, 40.0],
      [24.0, 16.0, 102.0, 36.0],
    ],
  ),
  (
    desktop,
    Size(880, 600),
    [
      [53.3, 170.0, 260.0, 260.0],
      [406.7, 185.0, 433.3, 50.0],
      [406.7, 239.0, 433.3, 28.0],
      [406.7, 283.0, 433.3, 52.0],
      [406.7, 347.0, 433.3, 48.0],
      [406.7, 399.0, 433.3, 40.0],
      [24.0, 16.0, 102.0, 36.0],
    ],
  ),
];

Map<String, Rect> _places(WidgetTester tester) => {
  'plant_box': rectOf(tester, 'plant_box'),
  'title': rectOf(tester, 'title'),
  'sentence': rectOf(tester, 'sentence'),
  'field_email': boxOfField(tester, 'field_email'),
  'main_button': rectOf(tester, 'main_button'),
  'bottom_line': rectOf(tester, 'bottom_line'),
  'language_button': rectOf(tester, 'language_button'),
};

void main() {
  final ar = NamaaStringsAr();
  final en = NamaaStringsEn();
  setUpAll(loadRealFonts);

  group('everything is where the design says', () {
    for (final (platform, size, boxes) in _layout) {
      testWidgets('at ${size.width.toInt()} by ${size.height.toInt()}', (
        tester,
      ) async {
        await _open(tester, platform: platform, size: size);
        await tester.pump(const Duration(seconds: 1));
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
        await tester.pump(const Duration(seconds: 1));
        var i = 0;
        for (final MapEntry(:key, :value) in _places(tester).entries) {
          final [x, y, w, h] = boxes[i++];
          if (key == 'language_button') continue;
          near(value, [size.width - x - w, y, w, h], key);
        }
        expect(find.text(en.forgotText), findsOneWidget);
        expect(find.text(en.forgotButton), findsOneWidget);
        expect(find.text(en.forgotRemembered), findsOneWidget);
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
          await pressMain(tester);
          page.account.sendAnswer = SignInProblem.offline;
          await tester.enterText(inputOf('field_email'), 'nour@mail.com');
          await pressMain(tester);
          await tester.pump(const Duration(seconds: 1));
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('the email', () {
    testWidgets('goes along to it, and back to signing in', (tester) async {
      await _open(tester, email: 'nour@mail.com');
      expect(find.text(ar.forgotText), findsOneWidget);
      expect(_written(tester), 'nour@mail.com');
      expect(_field(tester).autofillHints, [AutofillHints.username]);
      await tester.enterText(inputOf('field_email'), 'sara@mail.com');
      await tester.tap(find.widgetWithText(NamaaLink, ar.accountGoSignIn));
      await tester.pump();
      await tester.pump();
      expect(find.text(ar.signInText), findsOneWidget);
      expect(_written(tester), 'sara@mail.com');
    });

    testWidgets('a malformed one says so at once', (tester) async {
      await _open(tester, email: 'nour');
      expect(find.text(ar.accountEmailWrongForm), findsOneWidget);
    });

    for (final platform in const [mobile, desktop]) {
      testWidgets('gets the focus after a moment on ${platform.name}', (
        tester,
      ) async {
        await _open(tester, platform: platform, still: false, email: 'a@b.co');
        expect(_focused(tester), isTrue);
      });
    }

    testWidgets('empty, it gets the focus on the computer only', (
      tester,
    ) async {
      await _open(tester, platform: desktop, still: false);
      expect(_focused(tester), isTrue);
    });

    testWidgets('empty, a phone does not open its keyboard', (tester) async {
      await _open(tester, platform: mobile, still: false);
      expect(_focused(tester), isFalse);
    });
  });

  group('pressing', () {
    testWidgets('a malformed email says so, and sends nothing', (tester) async {
      final haptics = recordHaptics(tester);
      final page = await _open(tester);
      await pressMain(tester);
      await tester.pump();
      expect(find.text(ar.accountEmailWrongForm), findsOneWidget);
      expect(_focused(tester), isTrue);
      expect(haptics, ['errorNotification']);
      expect(page.account.sent, isEmpty);
    });

    testWidgets('is busy, then opens the code', (tester) async {
      final page = await _open(tester, email: 'nour@mail.com');
      page.account.sendHold = Completer();
      await pressMain(tester);
      expect(find.text(ar.forgotBusy), findsOneWidget);
      expect(_field(tester).readOnly, isTrue);
      expect(
        tester
            .widget<NamaaLink>(
              find.widgetWithText(NamaaLink, ar.accountGoSignIn),
            )
            .onPressed,
        isNull,
      );
      page.account.sendHold!.complete();
      await tester.pump();
      await tester.pump();
      expect(page.account.sent, [(CodeKind.recover, 'nour@mail.com')]);
      expect(find.text(ar.codeTextForgot), findsOneWidget);
    });

    testWidgets('is what Enter does', (tester) async {
      final page = await _open(tester, email: 'nour@mail.com');
      await tester.showKeyboard(inputOf('field_email'));
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pump();
      await tester.pump();
      expect(page.account.sent, hasLength(1));
    });

    for (final (problem, words) in [
      (SignInProblem.offline, ar.commonOffline),
      (SignInProblem.tooMany, ar.commonTooMany),
      (SignInProblem.unexpected, ar.commonUnexpected),
    ]) {
      testWidgets('${problem.name} is told above the button', (tester) async {
        final page = await _open(tester, email: 'nour@mail.com');
        page.account.sendAnswer = problem;
        await pressMain(tester);
        expect(find.text(words), findsOneWidget);
        expect(find.text(ar.forgotText), findsOneWidget);
        expect(_written(tester), 'nour@mail.com');
      });
    }
  });

  group('leaving', () {
    testWidgets('by Esc on the computer', (tester) async {
      await _open(tester, platform: desktop);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      await tester.pump();
      expect(find.text(ar.signInText), findsOneWidget);
    });

    testWidgets('by Back on Android', (tester) async {
      await _open(tester, platform: TargetPlatform.android);
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump();
      expect(find.text(ar.signInText), findsOneWidget);
    });
  });
}
