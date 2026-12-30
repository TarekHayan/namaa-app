import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/namaa_localizations.dart';
import 'package:namaa/app/theme/namaa_theme.dart';
import 'package:namaa/app/widgets/namaa_field.dart';
import 'package:namaa/app/widgets/namaa_plant.dart';
import 'package:namaa/core/sign_in/potted_plant.dart';
import 'package:namaa/core/sign_in/sign_in_page.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/account/browser_return.dart';
import 'package:namaa/foundation/account/sent_codes.dart';
import 'package:namaa/foundation/account/sign_in_problem.dart';
import 'package:namaa/foundation/settings/device_settings_cubit.dart';
import 'package:namaa/l10n/namaa_strings.dart';

import '../../support/app_host.dart';
import '../../support/namaa_host.dart';

/// Answers each thing that the pages ask as the test says.
class FakeAccount extends TestAccount {
  SignInProblem? answer;
  Completer<void>? hold;
  int asked = 0;

  SignInProblem? signInAnswer;
  Completer<void>? signInHold;
  final entered = <(String, String)>[];

  /// The account opens before the answer, as the real one does.
  bool opens = false;

  SignInProblem? codeAnswer;

  /// What a code that is taken makes of the account.
  AccountState? codeOpens = SignedIn(SomeAccount());
  Completer<void>? codeHold;
  final confirmed = <(String, String, String)>[];

  SignInProblem? sendAnswer;
  Completer<void>? sendHold;
  final sent = <(CodeKind, String)>[];

  @override
  Future<SignInProblem?> createAccount({
    required String email,
    required String password,
  }) async {
    asked++;
    await hold?.future;
    if (answer == null &&
        codes.untilNext(CodeKind.confirm, email) == Duration.zero) {
      codes.sent(CodeKind.confirm, email);
    }
    return answer;
  }

  @override
  Future<SignInProblem?> signIn({
    required String email,
    required String password,
  }) async {
    entered.add((email, password));
    await signInHold?.future;
    if (opens && signInAnswer == null) {
      now(SignedIn(SomeAccount()));
      await Future<void>.delayed(Duration.zero);
    }
    return signInAnswer;
  }

  /// Each page that the browser would come back to.
  final googled = <ReturnPage>[];

  /// The trip to Google that is waited for.
  Completer<GoogleAnswer>? google;
  int agains = 0, cancels = 0;

  /// The browser opens once more.
  bool againOpens = true;

  /// The account is opening, so it cannot be cancelled.
  bool entering = false;

  /// How often Google's window was opened, and the try that is waited for.
  int windows = 0;
  Completer<GoogleAnswer>? window;

  /// Says that an account was chosen in the window.
  void Function()? accountChosen;

  @override
  Future<GoogleAnswer> signInWithGoogleInWindow({void Function()? onChosen}) {
    windows++;
    accountChosen = onChosen;
    return (window = Completer()).future;
  }

  @override
  Future<GoogleAnswer> signInWithGoogleInBrowser(ReturnPage page) {
    googled.add(page);
    return (google = Completer()).future;
  }

  @override
  Future<bool> openGoogleAgain() async {
    agains++;
    return againOpens;
  }

  @override
  bool cancelGoogle() {
    if (entering) return false;
    cancels++;
    if (google case final trip? when !trip.isCompleted) {
      trip.complete(const GoogleCancelled());
    }
    return true;
  }

  @override
  Future<SignInProblem?> confirmEmail({
    required String email,
    required String code,
    required String password,
  }) async {
    confirmed.add((email, code, password));
    await codeHold?.future;
    if (codeOpens case final opened? when codeAnswer == null) now(opened);
    return codeAnswer;
  }

  /// Each code of a forgotten password. [codeAnswer] and [codeHold] are its
  /// answer too.
  final recovered = <(String, String)>[];

  SignInProblem? chooseAnswer;
  Completer<void>? chooseHold;
  final chosen = <String>[];

  /// What a new password that is taken makes of the account.
  AccountState chooseOpens = SignedIn(SomeAccount());

  /// How often a recovery was given up.
  int left = 0;

  @override
  Future<SignInProblem?> confirmRecovery({
    required String email,
    required String code,
  }) async {
    recovered.add((email, code));
    await codeHold?.future;
    return codeAnswer;
  }

  @override
  Future<SignInProblem?> chooseNewPassword(String password) async {
    chosen.add(password);
    await chooseHold?.future;
    if (chooseAnswer == null) {
      now(chooseOpens);
      await Future<void>.delayed(Duration.zero);
    }
    return chooseAnswer;
  }

  @override
  Future<void> leaveRecovery() async => left++;

  @override
  Future<SignInProblem?> sendCode(CodeKind kind, String email) async {
    sent.add((kind, email));
    await sendHold?.future;
    if (sendAnswer == null) codes.sent(kind, email);
    return sendAnswer;
  }
}

/// What the page did to the world around it.
class SignInHost {
  final account = FakeAccount();
  late final DeviceSettingsCubit settings;
  int ins = 0;

  /// The server signs this device out, as the real account does it.
  void endedByServer() {
    account.now(const SignedOut(byServer: true, usedBefore: true));
  }

  /// Where the app opens from.
  Offset? from;
}

Future<SignInHost> pumpSignIn(
  WidgetTester tester, {
  TargetPlatform platform = mobile,
  Size? size,
  String language = 'ar',
  double textScale = 1,
  bool still = true,
  bool? apple,
  bool? terms,
  NamaaPlantOnItsWay? plant,
  Brightness brightness = Brightness.light,
  Key? boundary,
  bool signedInBefore = false,
  bool endedByServer = false,
  AccountState? account,
}) async {
  final page = SignInHost();
  page.account.codes = SentCodes(now: () => tester.binding.clock.now());
  tester.view
    ..physicalSize =
        size ??
        (platform == mobile || platform == TargetPlatform.android
            ? const Size(390, 844)
            : const Size(1280, 800))
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  page.account.now(
    account ?? SignedOut(byServer: endedByServer, usedBefore: signedInBefore),
  );
  final settings = page.settings = testSettings();
  page.account.settings = settings;
  addTearDown(page.account.close);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<AccountCubit>.value(value: page.account),
        BlocProvider<DeviceSettingsCubit>.value(value: settings),
      ],
      child: RepaintBoundary(
        key: boundary,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: namaaTheme(brightness).copyWith(platform: platform),
          locale: Locale(language),
          supportedLocales: NamaaStrings.supportedLocales,
          localizationsDelegates: namaaLocalizations,
          builder: (context, app) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              disableAnimations: still,
            ),
            child: app!,
          ),
          home: SignInPage(
            plant: plant,
            apple: apple ?? false,
            terms: terms ?? false,
            onIn: (from) {
              page.ins++;
              page.from = from;
            },
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return page;
}

/// Time passes, while the plant keeps living.
Future<void> pumpFor(WidgetTester tester, int ms) async {
  for (var i = 0; i < ms; i += 20) {
    await tester.pump(const Duration(milliseconds: 20));
  }
}

Finder byName(String key) => find.byKey(Key(key));
Rect rectOf(WidgetTester tester, String key) => tester.getRect(byName(key));

Finder inputOf(String field) =>
    find.descendant(of: byName(field), matching: find.byType(TextField));

PottedPlantMotion motionOf(WidgetTester tester) =>
    (tester
                .widget<CustomPaint>(
                  find.descendant(
                    of: find.byType(PottedPlant),
                    matching: find.byType(CustomPaint),
                  ),
                )
                .painter!
            as PottedPlantPainter)
        .motion;

void near(Rect at, List<double> box, String what) {
  final want = Rect.fromLTWH(box[0], box[1], box[2], box[3]);
  for (final (got, asked, side) in [
    (at.left, want.left, 'left'),
    (at.top, want.top, 'top'),
    (at.width, want.width, 'width'),
    (at.height, want.height, 'height'),
  ]) {
    expect(got, closeTo(asked, 1.5), reason: '$what $side: $at, not $want');
  }
}

/// Fills in the create screen and presses its button.
Future<void> makeAccount(
  WidgetTester tester, {
  String email = 'nour@mail.com',
}) async {
  await tester.enterText(inputOf('field_email'), email);
  await tester.enterText(inputOf('field_password'), 'namaa#2026');
  await tester.pump();
  await tester.ensureVisible(byName('main_button'));
  await tester.pump();
  await tester.tap(byName('main_button'));
  await tester.pump();
  await tester.pump();
}

/// Presses the button of the screen.
Future<void> pressMain(WidgetTester tester) async {
  await tester.ensureVisible(byName('main_button'));
  await tester.pump();
  await tester.tap(byName('main_button'));
  await tester.pump();
  await tester.pump();
}

/// Goes from signing in to where a forgotten password begins.
Future<void> toForgot(WidgetTester tester) async {
  await tester.ensureVisible(byName('forgot_link'));
  await tester.pump();
  await tester.tap(byName('forgot_link'));
  await tester.pump();
  await tester.pump();
}

/// Goes on from there to the code.
Future<void> toRecoveryCode(
  WidgetTester tester, {
  String email = 'nour@mail.com',
}) async {
  await toForgot(tester);
  // The screen before it has left.
  await pumpFor(tester, 600);
  await tester.enterText(inputOf('field_email'), email);
  await tester.pump();
  await pressMain(tester);
}

/// Writes the whole code.
Future<void> typeCode(WidgetTester tester, [String code = '123456']) async {
  await tester.enterText(byName('field_code'), code);
  await tester.pump();
  await tester.pump();
}

/// The box of a field with its label, without the line under it.
Rect boxOfField(WidgetTester tester, String field) {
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
