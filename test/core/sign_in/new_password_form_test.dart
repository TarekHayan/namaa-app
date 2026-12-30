import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/widgets/namaa_link.dart';
import 'package:namaa/app/widgets/namaa_password_rules.dart';
import 'package:namaa/core/sign_in/logic/sign_in_cubit.dart';
import 'package:namaa/core/sign_in/logic/sign_in_state.dart';
import 'package:namaa/foundation/account/password_rule.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/account/sent_codes.dart';
import 'package:namaa/foundation/account/sign_in_problem.dart';
import 'package:namaa/l10n/namaa_strings_ar.dart';
import 'package:namaa/l10n/namaa_strings_en.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../support/account_device.dart';
import '../../support/app_host.dart';
import '../../support/namaa_host.dart';
import '../../support/real_fonts.dart';
import '../../support/test_server.dart';
import 'sign_in_host.dart';

/// Opens the page where someone signed out, and goes to the new password.
Future<SignInHost> _open(
  WidgetTester tester, {
  TargetPlatform platform = mobile,
  Size? size,
  String language = 'ar',
  double textScale = 1,
  bool still = true,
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
  await toRecoveryCode(tester);
  if (!still) await pumpFor(tester, 1500);
  await typeCode(tester);
  // The boxes gather before the drop leaves them.
  if (!still) await pumpFor(tester, 600);
  return page;
}

TextField _field(WidgetTester tester) =>
    tester.widget(inputOf('field_password'));
bool _focused(WidgetTester tester) => _field(tester).focusNode!.hasFocus;

Future<void> _write(WidgetTester tester, [String text = 'namaa#2026']) async {
  await tester.enterText(inputOf('field_password'), text);
  await tester.pump();
}

/// From `layout.json`: the plant, the title, the sentence, the field, its
/// three rules, the button, the last line and the language.
const _layout = [
  (
    mobile,
    Size(390, 844),
    [
      [109.0, 56.0, 172.0, 172.0],
      [24.0, 228.0, 342.0, 40.0],
      [24.0, 272.0, 342.0, 28.0],
      [24.0, 324.0, 342.0, 88.0],
      [239.1, 416.0, 102.9, 22.0],
      [183.6, 416.0, 39.5, 22.0],
      [100.8, 416.0, 66.8, 22.0],
      [24.0, 462.0, 342.0, 56.0],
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
      [209.1, 384.0, 102.9, 22.0],
      [153.6, 384.0, 39.5, 22.0],
      [70.8, 384.0, 66.8, 22.0],
      [24.0, 430.0, 312.0, 56.0],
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
      [279.1, 416.0, 102.9, 22.0],
      [223.6, 416.0, 39.5, 22.0],
      [140.8, 416.0, 66.8, 22.0],
      [24.0, 462.0, 382.0, 56.0],
      [24.0, 868.0, 382.0, 48.0],
      [24.0, 12.0, 112.0, 48.0],
    ],
  ),
  (
    desktop,
    Size(1280, 800),
    [
      [106.7, 240.0, 320.0, 320.0],
      [646.7, 247.0, 520.0, 58.0],
      [646.7, 309.0, 520.0, 30.0],
      [646.7, 371.0, 520.0, 60.0],
      [1039.8, 435.0, 102.9, 22.0],
      [976.3, 435.0, 39.5, 22.0],
      [885.5, 435.0, 66.8, 22.0],
      [646.7, 481.0, 520.0, 56.0],
      [646.7, 553.0, 520.0, 40.0],
      [24.0, 16.0, 102.0, 36.0],
    ],
  ),
  (
    desktop,
    Size(1920, 936),
    [
      [200.0, 268.0, 400.0, 400.0],
      [1060.0, 296.0, 600.0, 68.0],
      [1060.0, 368.0, 600.0, 34.0],
      [1060.0, 442.0, 600.0, 68.0],
      [1529.1, 514.0, 102.9, 22.0],
      [1465.6, 514.0, 39.5, 22.0],
      [1374.8, 514.0, 66.8, 22.0],
      [1060.0, 560.0, 600.0, 64.0],
      [1060.0, 640.0, 600.0, 40.0],
      [24.0, 16.0, 102.0, 36.0],
    ],
  ),
  (
    desktop,
    Size(880, 600),
    [
      [53.3, 170.0, 260.0, 260.0],
      [406.7, 172.0, 433.3, 50.0],
      [406.7, 226.0, 433.3, 28.0],
      [406.7, 270.0, 433.3, 52.0],
      [713.1, 326.0, 102.9, 22.0],
      [649.6, 326.0, 39.5, 22.0],
      [558.8, 326.0, 66.8, 22.0],
      [406.7, 360.0, 433.3, 48.0],
      [406.7, 412.0, 433.3, 40.0],
      [24.0, 16.0, 102.0, 36.0],
    ],
  ),
];

Map<String, Rect> _places(WidgetTester tester) => {
  'plant_box': rectOf(tester, 'plant_box'),
  'title': rectOf(tester, 'title'),
  'sentence': rectOf(tester, 'sentence'),
  'field_password': boxOfField(tester, 'field_password'),
  for (final rule in PasswordRule.values)
    rule.name: tester.getRect(find.byKey(ValueKey(rule))),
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
        await _write(tester, 'nama');
        FocusManager.instance.primaryFocus?.unfocus();
        // The incomplete password says so on leaving, so it is written anew.
        await tester.pump();
        await _write(tester, 'namaa#2026');
        await tester.pump(const Duration(seconds: 1));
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
        // The English sentence takes a second line on the phone, and what is
        // under it goes down with it.
        final lines = platform == mobile ? 28.0 : 0.0;
        var i = 0;
        for (final MapEntry(:key, :value) in _places(tester).entries) {
          final [x, y, w, h] = boxes[i++];
          if (key == 'language_button') continue;
          final sentence = key == 'sentence';
          final under = i > 3 && key != 'bottom_line';
          // The words are not as wide as the Arabic ones: the line begins
          // where the Arabic one ends.
          if (PasswordRule.values.any((rule) => rule.name == key)) {
            expect(value.top, closeTo(y + lines, 1.5), reason: key);
            expect(value.height, closeTo(h, 1.5), reason: key);
            if (key == PasswordRule.length.name) {
              expect(value.left, closeTo(size.width - x - w, 1.5));
            }
            continue;
          }
          near(value, [
            size.width - x - w,
            under ? y + lines : y,
            w,
            sentence ? h + lines : h,
          ], key);
        }
        expect(find.text(en.newPasswordText), findsOneWidget);
        expect(find.text(en.newPasswordButton), findsOneWidget);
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
          page.account.chooseAnswer = SignInProblem.offline;
          await _write(tester);
          await pressMain(tester);
          await tester.pump(const Duration(seconds: 1));
          expect(page.account.chosen, hasLength(1));
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('the focus', () {
    for (final platform in const [mobile, desktop]) {
      testWidgets('comes 1000 after arriving with the drop on '
          '${platform.name}', (tester) async {
        await _open(tester, platform: platform, still: false);
        expect(find.text(ar.newPasswordText), findsOneWidget);
        await pumpFor(tester, 900);
        expect(_focused(tester), isFalse);
        await pumpFor(tester, 140);
        expect(_focused(tester), isTrue);
      });

      testWidgets('comes 500 after arriving without it on ${platform.name}', (
        tester,
      ) async {
        await _open(tester, platform: platform);
        await tester.pump(const Duration(milliseconds: 440));
        expect(_focused(tester), isFalse);
        await tester.pump(const Duration(milliseconds: 80));
        expect(_focused(tester), isTrue);
      });
    }
  });

  group('the form', () {
    testWidgets('tells a password manager whose password it is', (
      tester,
    ) async {
      await _open(tester);
      await tester.pump(const Duration(milliseconds: 600));
      expect(_field(tester).autofillHints, [AutofillHints.newPassword]);
      expect(byName('field_email'), findsNothing);
      final fields = tester.testTextInput.setClientArgs!['fields'] as List;
      final filled = [
        for (final field in fields.cast<Map<String, dynamic>>())
          field['autofill'] as Map<String, dynamic>,
      ];
      final username = filled.singleWhere(
        (field) => (field['hints'] as List).contains(AutofillHints.username),
      );
      expect((username['editingValue'] as Map)['text'], 'nour@mail.com');
    });

    testWidgets('says an incomplete and a leaked password as creating does', (
      tester,
    ) async {
      final page = await _open(tester);
      NamaaPasswordRules rules() =>
          tester.widget(find.byType(NamaaPasswordRules));
      expect(rules().missing, isFalse);
      await _write(tester, '1234567');
      final under = rectOf(tester, 'main_button');
      await pressMain(tester);
      await tester.pumpAndSettle();
      expect(rules().missing, isTrue);
      expect(rules().met, {PasswordRule.number});
      expect(rectOf(tester, 'main_button'), under);
      expect(page.account.chosen, isEmpty);
      page.account.chooseAnswer = SignInProblem.leakedPassword;
      await _write(tester);
      await pressMain(tester);
      expect(find.text(ar.accountPasswordLeaked), findsOneWidget);
      expect(find.byType(NamaaPasswordRules), findsNothing);
      await _write(tester, 'namaa#20266');
      await tester.pumpAndSettle();
      expect(find.byType(NamaaPasswordRules), findsOneWidget);
    });

    testWidgets('a tick is felt when it is complete', (tester) async {
      await _open(tester, platform: mobile);
      await tester.pump(const Duration(seconds: 1));
      final haptics = recordHaptics(tester);
      await _write(tester, '12345678');
      expect(haptics, isEmpty);
      await _write(tester, '12345678#');
      await tester.pump();
      expect(haptics, ['selectionClick']);
    });

    testWidgets('is busy while it saves, and then opens the app', (
      tester,
    ) async {
      final page = await _open(tester);
      var saved = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.textInput,
        (call) async {
          if (call.method == 'TextInput.finishAutofillContext') saved++;
          return null;
        },
      );
      page.account.chooseHold = Completer();
      await _write(tester);
      await pressMain(tester);
      expect(find.text(ar.newPasswordBusy), findsOneWidget);
      expect(_field(tester).readOnly, isTrue);
      expect(
        tester
            .widget<NamaaLink>(
              find.widgetWithText(NamaaLink, ar.accountGoSignIn),
            )
            .onPressed,
        isNull,
      );
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(page.account.left, 0);
      expect(page.ins, 0);

      page.account.chooseHold!.complete();
      await tester.pump(const Duration(milliseconds: 10));
      await tester.pump();
      expect(page.account.chosen, ['namaa#2026']);
      expect(page.ins, 1);
      expect(saved, 1);
    });

    testWidgets('waits for the data when the account is getting ready', (
      tester,
    ) async {
      final page = await _open(tester);
      page.account.chooseOpens = GettingReady(SomeAccount());
      await _write(tester);
      await pressMain(tester);
      await tester.pump(const Duration(milliseconds: 10));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(ar.readyTitle), findsOneWidget);
      expect(page.ins, 0);
    });

    testWidgets('a recovery that is gone starts over on the email', (
      tester,
    ) async {
      final page = await _open(tester);
      page.account.chooseAnswer = SignInProblem.wrongCode;
      await _write(tester);
      await pressMain(tester);
      await tester.pump(const Duration(milliseconds: 10));
      expect(find.text(ar.forgotText), findsOneWidget);
      expect(find.text(ar.commonUnexpected), findsOneWidget);
      expect(
        tester.widget<TextField>(inputOf('field_email')).controller!.text,
        'nour@mail.com',
      );
    });
  });

  group('giving it up goes to signing in with the email', () {
    Future<void> check(WidgetTester tester, SignInHost page) async {
      await tester.pump();
      await tester.pump();
      expect(page.account.left, 1);
      expect(find.text(ar.signInText), findsOneWidget);
      expect(
        tester.widget<TextField>(inputOf('field_email')).controller!.text,
        'nour@mail.com',
      );
    }

    testWidgets('by the last line', (tester) async {
      final page = await _open(tester);
      await tester.tap(find.widgetWithText(NamaaLink, ar.accountGoSignIn));
      await check(tester, page);
    });

    testWidgets('by Esc on the computer', (tester) async {
      final page = await _open(tester, platform: desktop);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await check(tester, page);
    });

    testWidgets('by Back on Android', (tester) async {
      final page = await _open(tester, platform: TargetPlatform.android);
      await tester.binding.handlePopRoute();
      await check(tester, page);
    });
  });

  group('the whole way on the server', () {
    late LocalServer server;

    setUpAll(() async => server = await LocalServer.start());
    tearDownAll(() => server.stop());

    const password = 'namaa#2026';

    /// An account with a password, and another device that is signed in to it.
    Future<(String, String)> someone() async {
      final email = 'forgot-${const Uuid().v4()}@test.invalid';
      final other = SupabaseClient(
        server.environment.serverUrl,
        server.environment.serverKey,
        authOptions: const AuthClientOptions(
          authFlowType: AuthFlowType.implicit,
        ),
      );
      addTearDown(other.dispose);
      final made = await other.auth.signUp(email: email, password: password);
      final id = made.user!.id;
      await other.auth.verifyOTP(
        type: OtpType.signup,
        email: email,
        token: await server.latestCode(email, CodeKind.confirm),
      );
      await server.letTheMinutePass();
      return (email, id);
    }

    /// Up to the screen of the new password.
    Future<SignInCubit> recover(AccountDevice device, String email) async {
      final cubit = SignInCubit(device.account);
      addTearDown(cubit.close);
      cubit
        ..moveTo(SignInScreen.signIn)
        ..emailChanged(email)
        ..moveTo(SignInScreen.forgot);
      await cubit.sendRecovery();
      await cubit.check(await server.latestCode(email, CodeKind.recover));
      cubit.settled(still: false);
      expect(cubit.state.screen, SignInScreen.newPassword);
      return cubit;
    }

    test('the old password as the new one is taken, and only this device '
        'stays', () async {
      final device = AccountDevice(server);
      await device.start();
      final (email, id) = await someone();
      expect(await server.sessionsOf(id), 1);

      final cubit = await recover(device, email);
      cubit.passwordChanged(password);
      await cubit.choosePassword();
      // The data is on its way.
      expect(cubit.state.screen, SignInScreen.ready);
      await device.ready();
      expect(device.opened.id, id);
      expect(await server.sessionsOf(id), 1);
      expect(device.session.accountId, id);
      expect(device.heard.errors, isEmpty);
    });

    test('closing the app on the new password begins again', () async {
      final device = AccountDevice(server);
      await device.start();
      final (email, _) = await someone();
      await recover(device, email);
      await pumpEventQueue();

      await device.start();
      await pumpEventQueue();
      expect(device.account.state, isA<SignedOut>());
      expect(device.session.accountId, isNull);
      final again = SignInCubit(device.account);
      addTearDown(again.close);
      // No account was ever open on this device.
      expect(again.state.screen, SignInScreen.create);
    });
  });
}
