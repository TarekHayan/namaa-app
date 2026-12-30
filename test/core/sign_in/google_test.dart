import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/google_colors.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_loader.dart';
import 'package:namaa/core/sign_in/pieces/other_ways.dart';
import 'package:namaa/core/sign_in/potted_plant.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/account/sign_in_problem.dart';
import 'package:namaa/l10n/namaa_strings_ar.dart';

import '../../support/app_host.dart';
import '../../support/namaa_host.dart';
import '../../support/real_fonts.dart';
import 'sign_in_host.dart';

final _words = NamaaStringsAr();

/// What the device says of its connection.
var _connection = 'wifi';

Future<SignInHost> _open(
  WidgetTester tester, {
  TargetPlatform platform = desktop,
  Size? size,
  bool signedInBefore = true,
  bool endedByServer = false,
  Brightness brightness = Brightness.light,
  bool still = true,
  bool apple = false,
}) {
  _connection = 'wifi';
  const channel = MethodChannel('dev.fluttercommunity.plus/connectivity');
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel, (_) async => [_connection]);
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  return pumpSignIn(
    tester,
    platform: platform,
    size: size,
    signedInBefore: signedInBefore,
    endedByServer: endedByServer,
    brightness: brightness,
    still: still,
    apple: apple,
  );
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.ensureVisible(byName(key));
  await tester.pump();
  await tester.tap(byName(key));
  await tester.pump();
  await tester.pump();
}

Future<void> _write(WidgetTester tester) async {
  await tester.enterText(inputOf('field_email'), 'nour@mail.com');
  await tester.enterText(inputOf('field_password'), 'namaa#2026');
  await tester.pump();
}

/// The form is back, with everything as written.
void _backAsWritten(WidgetTester tester) {
  String written(String field) =>
      tester.widget<TextField>(inputOf(field)).controller!.text;
  expect(byName('google_again'), findsNothing);
  expect(written('field_email'), 'nour@mail.com');
  expect(written('field_password'), 'namaa#2026');
}

PottedPlant _plant(WidgetTester tester) =>
    tester.widget(find.byType(PottedPlant));

/// Answers the try that is waited for, through the browser or the window.
Future<void> _answer(
  WidgetTester tester,
  Completer<GoogleAnswer> waited,
  GoogleAnswer answer,
) async {
  waited.complete(answer);
  await tester.pump();
  await tester.pump();
}

void main() {
  setUpAll(loadRealFonts);

  group('the screen', () {
    // From `layout.json`: the title, the sentence, "cancel" and the plant.
    for (final (size, title, sentence, cancel, plant) in [
      (
        const Size(1280, 800),
        [646.7, 338.0, 520.0, 58.0],
        [646.7, 400.0, 520.0, 30.0],
        [912.3, 454.0, 78.4, 48.0],
        [106.7, 240.0, 320.0, 320.0],
      ),
      (
        const Size(1920, 936),
        [1060.0, 399.0, 600.0, 68.0],
        [1060.0, 471.0, 600.0, 34.0],
        [1405.6, 529.0, 78.4, 48.0],
        [200.0, 268.0, 400.0, 400.0],
      ),
      (
        const Size(880, 600),
        [406.7, 235.0, 433.3, 50.0],
        [406.7, 289.0, 433.3, 28.0],
        [585.6, 341.0, 78.4, 48.0],
        [53.3, 170.0, 260.0, 260.0],
      ),
    ]) {
      testWidgets('at ${size.width.toInt()} by ${size.height.toInt()}', (
        tester,
      ) async {
        await _open(tester, size: size);
        await _tap(tester, 'google');
        await pumpFor(tester, 600);
        expect(find.text(_words.googleText), findsOneWidget);
        expect(find.text(_words.googleAgain), findsOneWidget);
        expect(find.text(_words.googleCancel), findsOneWidget);
        near(rectOf(tester, 'title'), title, 'title');
        final said = rectOf(tester, 'sentence');
        near(said, sentence, 'sentence');
        // The buttons of the design have a line of 1 around them, so they are
        // that much wider there, and "cancel" starts a little further on here.
        final no = rectOf(tester, 'google_cancel');
        expect(no.top, closeTo(cancel[1], 1.5));
        expect(no.height, cancel[3]);
        expect(no.width, closeTo(cancel[2], 2.5));
        expect(no.left, closeTo(cancel[0], 5.5));
        final again = rectOf(tester, 'google_again');
        expect(again.right, closeTo(said.right, 1.5));
        expect(again.top, closeTo(no.top, 0.5));
        expect(again.height, 48);
        expect(again.left - no.right, closeTo(8, 0.5));
        near(_plant(tester).box, plant, 'plant');
        expect(byName('language_button'), findsOneWidget);
        expect(byName('bottom_line'), findsNothing);
      });
    }

    testWidgets('has the whole plant, awake and not thirsty', (tester) async {
      await _open(tester, signedInBefore: false);
      await _tap(tester, 'google');
      final plant = _plant(tester);
      expect((plant.growth, plant.sleep, plant.thirst), (1, 0, 0));
    });
  });

  group('going back', () {
    for (final esc in [true, false]) {
      testWidgets('with ${esc ? 'Esc' : '"cancel"'} keeps what was written', (
        tester,
      ) async {
        final page = await _open(tester, signedInBefore: false);
        await _write(tester);
        await _tap(tester, 'google');
        if (esc) {
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pump();
          await tester.pump();
        } else {
          await _tap(tester, 'google_cancel');
        }
        await pumpFor(tester, 600);
        expect(page.account.cancels, 1);
        // Still creating an account.
        expect(byName('forgot_link'), findsNothing);
        _backAsWritten(tester);
      });
    }

    testWidgets('after a refusal on the page of Google, with no message', (
      tester,
    ) async {
      final page = await _open(tester, endedByServer: true);
      await _write(tester);
      await _tap(tester, 'google');
      await _answer(tester, page.account.google!, const GoogleCancelled());
      await pumpFor(tester, 600);
      _backAsWritten(tester);
      expect(find.text(_words.signInSafety), findsNothing);
      expect(find.text(_words.commonUnexpected), findsNothing);
      expect(_plant(tester).sleep, 0);
    });

    testWidgets('after a failure, with its news', (tester) async {
      final page = await _open(tester);
      await _write(tester);
      for (final (problem, news) in [
        (SignInProblem.offline, _words.commonOffline),
        (SignInProblem.tooMany, _words.commonTooMany),
        (SignInProblem.unexpected, _words.commonUnexpected),
      ]) {
        await _tap(tester, 'google');
        await _answer(tester, page.account.google!, GoogleFailed(problem));
        await pumpFor(tester, 600);
        expect(find.text(news), findsOneWidget);
        _backAsWritten(tester);
      }
    });

    testWidgets('when the browser does not open again', (tester) async {
      final page = await _open(tester);
      await _write(tester);
      await _tap(tester, 'google');
      await _tap(tester, 'google_again');
      expect(page.account.agains, 1);
      expect(byName('google_again'), findsOneWidget);
      page.account.againOpens = false;
      await _tap(tester, 'google_again');
      await pumpFor(tester, 600);
      expect(find.text(_words.commonUnexpected), findsOneWidget);
      _backAsWritten(tester);
    });

    for (final still in [false, true]) {
      testWidgets('gives the focus back to the form, with animations '
          '${still ? 'off' : 'on'}', (tester) async {
        await _open(tester, still: still);
        bool focused() => tester
            .widget<TextField>(inputOf('field_email'))
            .focusNode!
            .hasFocus;
        await pumpFor(tester, 800);
        expect(focused(), isTrue);
        await _tap(tester, 'google');
        await pumpFor(tester, 600);
        await _tap(tester, 'google_cancel');
        await pumpFor(tester, 800);
        expect(focused(), isTrue);
      });
    }

    testWidgets('by closing the page gives the try up', (tester) async {
      final page = await _open(tester);
      await _tap(tester, 'google');
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(page.account.cancels, 1);
    });

    testWidgets('not while the account is opening', (tester) async {
      final page = await _open(tester);
      await _tap(tester, 'google');
      page.account.entering = true;
      await _tap(tester, 'google_cancel');
      expect(byName('google_again'), findsOneWidget);
    });
  });

  testWidgets('without internet the form stays and says so', (tester) async {
    final page = await _open(tester);
    await _write(tester);
    _connection = 'none';
    await _tap(tester, 'google');
    await pumpFor(tester, 600);
    expect(page.account.googled, isEmpty);
    expect(find.text(_words.commonOffline), findsOneWidget);
    _backAsWritten(tester);
  });

  testWidgets('the browser is told the words of the app', (tester) async {
    final page = await _open(tester);
    await _tap(tester, 'google');
    final told = page.account.googled.single;
    expect(told.title, _words.googleDoneTitle);
    expect(told.text, _words.googleDoneText);
    expect((told.language, told.rightToLeft), ('ar', true));
    expect(told.light.background, NamaaColors.light.bg);
    expect(told.dark.background, NamaaColors.dark.bg);
  });

  group('when it worked', () {
    for (final (platform, way) in [(desktop, 'browser'), (mobile, 'window')]) {
      testWidgets('by the $way, no password is saved', (tester) async {
        final page = await _open(tester, platform: platform);
        await _tap(tester, 'google');
        final saves = <Object?>[];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.textInput,
          (call) async {
            if (call.method == 'TextInput.finishAutofillContext') {
              saves.add(call.arguments);
            }
            return null;
          },
        );
        page.account.now(SignedIn(SomeAccount()));
        await tester.pump();
        await _answer(
          tester,
          (page.account.google ?? page.account.window)!,
          const GoogleWorked(),
        );
        expect(saves, [false]);
        await pumpFor(tester, 600);
      });
    }

    testWidgets('the app opens', (tester) async {
      final page = await _open(tester);
      await _tap(tester, 'google');
      page.account.now(SignedIn(SomeAccount()));
      await tester.pump();
      expect(page.ins, 0);
      await _answer(tester, page.account.google!, const GoogleWorked());
      await pumpFor(tester, 600);
      expect(page.ins, 1);
    });

    testWidgets('the data is waited for first', (tester) async {
      final page = await _open(tester);
      await _tap(tester, 'google');
      page.account.now(GettingReady(SomeAccount()));
      await tester.pump();
      await _answer(tester, page.account.google!, const GoogleWorked());
      await pumpFor(tester, 1000);
      expect(byName('ready_ready'), findsOneWidget);
      expect(page.ins, 0);
    });
  });

  testWidgets('a busy form ignores Google', (tester) async {
    final page = await _open(tester);
    page.account.signInHold = Completer();
    await _write(tester);
    await _tap(tester, 'main_button');
    await _tap(tester, 'google');
    expect(page.account.googled, isEmpty);
    expect(byName('google_again'), findsNothing);
  });

  testWidgets('Android takes the window, not the browser', (tester) async {
    final page = await _open(tester, platform: TargetPlatform.android);
    await _tap(tester, 'google');
    expect(page.account.googled, isEmpty);
    expect(page.account.windows, 1);
  });

  testWidgets('a computer takes the browser, not the window', (tester) async {
    final page = await _open(tester);
    await _tap(tester, 'google');
    expect(page.account.googled, hasLength(1));
    expect(page.account.windows, 0);
  });

  group('the window of a phone', () {
    Future<SignInHost> phone(
      WidgetTester tester, {
      bool signedInBefore = true,
    }) => _open(tester, platform: mobile, signedInBefore: signedInBefore);

    bool mainButtonBusy(WidgetTester tester) =>
        tester.widget<NamaaButton>(byName('main_button')).status ==
        NamaaButtonStatus.busy;

    /// Leaves whatever can be pressed.
    Future<void> press(WidgetTester tester, Finder what) async {
      await tester.ensureVisible(what);
      await tester.pump();
      await tester.tap(what, warnIfMissed: false);
      await tester.pump();
      await tester.pump();
    }

    testWidgets('opens over the form, which stays as it is', (tester) async {
      final page = await phone(tester);
      await _write(tester);
      final before = rectOf(tester, 'main_button');
      await _tap(tester, 'google');
      await pumpFor(tester, 600);
      expect(page.account.windows, 1);
      expect(page.account.googled, isEmpty);
      expect(byName('google_again'), findsNothing);
      expect(mainButtonBusy(tester), isFalse);
      expect(rectOf(tester, 'main_button'), before);
    });

    testWidgets('is one, however often the button is pressed', (tester) async {
      final page = await phone(tester);
      await tester.ensureVisible(byName('google'));
      await tester.pump();
      await tester.tap(byName('google'));
      await tester.tap(byName('google'));
      await tester.pump();
      await tester.pump();
      await press(tester, byName('google'));
      expect(page.account.windows, 1);
    });

    testWidgets('holds every action of the form', (tester) async {
      final page = await phone(tester);
      await _write(tester);
      await _tap(tester, 'google');
      await press(tester, byName('main_button'));
      await press(tester, byName('forgot_link'));
      await press(tester, find.text(_words.signInGoCreate));
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(page.account.entered, isEmpty);
      expect(byName('forgot_link'), findsOneWidget);
      final back = find.byWidgetPredicate((widget) => widget is PopScope);
      expect((tester.widget(back) as PopScope).canPop, isFalse);
      _backAsWritten(tester);
    });

    testWidgets('closed, leaves what was written and says nothing', (
      tester,
    ) async {
      final page = await phone(tester);
      await _write(tester);
      await _tap(tester, 'google');
      await _answer(tester, page.account.window!, const GoogleCancelled());
      await pumpFor(tester, 600);
      _backAsWritten(tester);
      expect(find.text(_words.commonUnexpected), findsNothing);
      expect(find.text(_words.commonOffline), findsNothing);
      // The form works again.
      await pressMain(tester);
      expect(page.account.entered, hasLength(1));
    });

    testWidgets('after a failure, its news and nothing cleared', (
      tester,
    ) async {
      final page = await phone(tester);
      await _write(tester);
      for (final (problem, news) in [
        (SignInProblem.offline, _words.commonOffline),
        (SignInProblem.tooMany, _words.commonTooMany),
        (SignInProblem.unexpected, _words.commonUnexpected),
      ]) {
        await _tap(tester, 'google');
        await _answer(tester, page.account.window!, GoogleFailed(problem));
        await pumpFor(tester, 600);
        expect(find.text(news), findsOneWidget);
        _backAsWritten(tester);
      }
    });

    testWidgets('closed after the account opened another way, goes on to it', (
      tester,
    ) async {
      final page = await phone(tester);
      await _tap(tester, 'google');
      page.account.now(SignedIn(SomeAccount()));
      await tester.pump();
      expect(page.ins, 0);
      await _answer(tester, page.account.window!, const GoogleCancelled());
      await pumpFor(tester, 600);
      expect(page.ins, 1);
    });

    for (final marks in [false, true]) {
      final button = marks ? 'the mark' : 'the button';

      testWidgets('$button shows the loader once an account is chosen', (
        tester,
      ) async {
        final page = await _open(tester, platform: mobile, apple: marks);
        final loader = find.descendant(
          of: byName('google'),
          matching: find.byType(NamaaLoader),
        );
        await _write(tester);
        for (final answered in <GoogleAnswer>[
          const GoogleFailed(SignInProblem.offline),
          const GoogleCancelled(),
        ]) {
          await _tap(tester, 'google');
          await pumpFor(tester, 600);
          final before = rectOf(tester, 'google');
          expect(loader, findsNothing);
          page.account.accountChosen!();
          await tester.pump();
          await pumpFor(tester, 600);
          expect(loader, findsOneWidget);
          expect(rectOf(tester, 'google'), before);
          if (!marks) {
            final shown = tester.widget<NamaaButton>(byName('google'));
            expect(shown.status, NamaaButtonStatus.busy);
            expect(shown.busyLabel, _words.accountGoogle);
          }
          await _answer(tester, page.account.window!, answered);
          await pumpFor(tester, 600);
          expect(loader, findsNothing);
          expect(rectOf(tester, 'google').size, before.size);
          expect(
            find.text(_words.commonOffline),
            answered is GoogleFailed ? findsOneWidget : findsNothing,
          );
          _backAsWritten(tester);
        }
      });
    }

    testWidgets('does not open without internet', (tester) async {
      final page = await phone(tester);
      await _write(tester);
      _connection = 'none';
      await _tap(tester, 'google');
      await pumpFor(tester, 600);
      expect(page.account.windows, 0);
      expect(find.text(_words.commonOffline), findsOneWidget);
      _backAsWritten(tester);
    });

    for (final creating in [true, false]) {
      final from = creating ? 'creating an account' : 'signing in';

      testWidgets('from $from, the app opens', (tester) async {
        final page = await phone(tester, signedInBefore: !creating);
        await _tap(tester, 'google');
        page.account.now(SignedIn(SomeAccount()));
        await tester.pump();
        expect(page.ins, 0);
        await _answer(tester, page.account.window!, const GoogleWorked());
        await pumpFor(tester, 600);
        expect(page.ins, 1);
      });

      testWidgets('from $from, the data is waited for', (tester) async {
        final page = await phone(tester, signedInBefore: !creating);
        await _tap(tester, 'google');
        page.account.now(GettingReady(SomeAccount()));
        await tester.pump();
        await _answer(tester, page.account.window!, const GoogleWorked());
        await pumpFor(tester, 1000);
        expect(byName('ready_ready'), findsOneWidget);
        expect(page.ins, 0);
      });
    }
  });

  for (final brightness in Brightness.values) {
    testWidgets('the mark of Google keeps its colors in ${brightness.name}', (
      tester,
    ) async {
      await _open(tester, brightness: brightness);
      await pumpFor(tester, 600);
      expect(tester.getSize(find.byType(GoogleMark)), const Size.square(22));
      expect(
        find.byType(GoogleMark),
        paints
          ..path(color: GoogleColors.red)
          ..path(color: GoogleColors.blue)
          ..path(color: GoogleColors.yellow)
          ..path(color: GoogleColors.green),
      );
    });
  }
}
