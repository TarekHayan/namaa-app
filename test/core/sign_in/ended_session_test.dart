import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/navigation/placeholder_page.dart';
import 'package:namaa/core/sign_in/plant_voyage.dart';
import 'package:namaa/core/sign_in/potted_plant.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/settings/device_settings.dart';
import 'package:namaa/foundation/sync/sync_cubit.dart';
import 'package:namaa/l10n/namaa_strings_ar.dart';
import 'package:namaa/l10n/namaa_strings_en.dart';

import '../../support/app_host.dart';
import '../../support/namaa_host.dart';
import '../../support/real_fonts.dart';
import 'sign_in_host.dart';

final _ar = NamaaStringsAr(), _en = NamaaStringsEn();

/// From `layout.json`, `sign_in`, in Arabic: the plant, the title, the sentence
/// with its one line, and the main button. The safety sentence may take a
/// second line, which moves the button down by as much.
const _layout = [
  (
    mobile,
    Size(390, 844),
    [118.0, 56.0, 154.0, 154.0],
    [24.0, 210.0, 342.0, 40.0],
    [24.0, 254.0, 342.0, 28.0],
    [24.0, 548.0, 342.0, 56.0],
  ),
  (
    mobile,
    Size(360, 640),
    [156.0, 12.0, 48.0, 48.0],
    [24.0, 72.0, 312.0, 40.0],
    [24.0, 116.0, 312.0, 28.0],
    [24.0, 390.0, 312.0, 56.0],
  ),
  (
    mobile,
    Size(430, 932),
    [129.0, 56.0, 172.0, 172.0],
    [24.0, 228.0, 382.0, 40.0],
    [24.0, 272.0, 382.0, 28.0],
    [24.0, 566.0, 382.0, 56.0],
  ),
  (
    desktop,
    Size(1280, 800),
    [106.7, 240.0, 320.0, 320.0],
    [646.7, 154.0, 520.0, 58.0],
    [646.7, 216.0, 520.0, 30.0],
    [646.7, 464.0, 520.0, 56.0],
  ),
  (
    desktop,
    Size(1920, 936),
    [200.0, 268.0, 400.0, 400.0],
    [1060.0, 195.0, 600.0, 68.0],
    [1060.0, 267.0, 600.0, 34.0],
    [1060.0, 543.0, 600.0, 64.0],
  ),
  (
    desktop,
    Size(880, 600),
    [53.3, 170.0, 260.0, 260.0],
    [406.7, 93.0, 433.3, 50.0],
    [406.7, 147.0, 433.3, 28.0],
    [406.7, 345.0, 433.3, 48.0],
  ),
];

Future<SignInHost> _ended(
  WidgetTester tester, {
  TargetPlatform platform = mobile,
  Size? size,
  String language = 'ar',
  double textScale = 1,
}) async {
  final page = await pumpSignIn(
    tester,
    platform: platform,
    size: size,
    language: language,
    textScale: textScale,
    signedInBefore: true,
    endedByServer: true,
  );
  await pumpFor(tester, 1000);
  return page;
}

String _written(WidgetTester tester, String field) =>
    tester.widget<TextField>(inputOf(field)).controller!.text;

void _expectSafety(WidgetTester tester) {
  expect(find.text(_ar.signInSafety), findsOneWidget);
  expect(find.text(_ar.signInText), findsNothing);
  expect(_written(tester, 'field_email'), isEmpty);
  expect(_written(tester, 'field_password'), isEmpty);
  expect(motionOf(tester).pose.small, greaterThan(40));
}

void main() {
  setUpAll(loadRealFonts);

  group('the sentence for safety', () {
    for (final (platform, size, plant, title, sentence, button) in _layout) {
      testWidgets('at ${size.width.toInt()} by ${size.height.toInt()}', (
        tester,
      ) async {
        await _ended(tester, platform: platform, size: size);
        near(rectOf(tester, 'plant_box'), plant, 'plant');
        near(rectOf(tester, 'title'), title, 'title');
        final line = rectOf(tester, 'sentence');
        final more = line.height - sentence[3];
        near(line, [...sentence.take(3), line.height], 'sentence');
        near(rectOf(tester, 'main_button'), [
          button[0],
          button[1] + more,
          button[2],
          button[3],
        ], 'button');
        _expectSafety(tester);
        expect(tester.takeException(), isNull);
      });
    }

    for (final (platform, size) in [
      (mobile, const Size(390, 844)),
      (desktop, const Size(1280, 800)),
    ]) {
      testWidgets('in English at $size', (tester) async {
        await _ended(tester, platform: platform, size: size, language: 'en');
        expect(find.text(_en.signInSafety), findsOneWidget);
        final line = rectOf(tester, 'sentence');
        final button = rectOf(tester, 'main_button');
        expect(line.bottom, lessThan(button.top));
        expect(button.bottom, lessThan(size.height));
        expect(tester.takeException(), isNull);
      });
    }

    for (final (platform, size) in [
      (mobile, const Size(360, 640)),
      (desktop, const Size(880, 600)),
    ]) {
      for (final language in ['ar', 'en']) {
        testWidgets('with large text at $size, $language', (tester) async {
          await _ended(
            tester,
            platform: platform,
            size: size,
            textScale: 2,
            language: language,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('is the usual one again after another screen', (tester) async {
      await _ended(tester);
      await tester.tap(find.text(_ar.signInGoCreate));
      await pumpFor(tester, 1000);
      await tester.tap(find.text(_ar.accountGoSignIn));
      await pumpFor(tester, 1000);
      expect(find.text(_ar.signInText), findsOneWidget);
      expect(find.text(_ar.signInSafety), findsNothing);
    });

    testWidgets('takes the place of waiting for the account', (tester) async {
      final account = SomeAccount()..sync.at(SyncStage.working);
      final page = await pumpSignIn(tester, account: GettingReady(account));
      await pumpFor(tester, 1000);
      page.endedByServer();
      await pumpFor(tester, 1500);
      _expectSafety(tester);
      expect(page.ins, 0);
    });
  });

  group('an open question gives way', () {
    /// The question over waiting for the account, or over a page of the app.
    Future<(TestAccount, SomeAccount, void Function())> ask(
      WidgetTester tester, {
      required bool inApp,
      int unsent = 0,
    }) async {
      final account = SomeAccount()
        ..sync.at(SyncStage.failing)
        ..sync.left(unsent);
      final TestAccount who;
      final void Function() end;
      if (inApp) {
        account.sync.at(SyncStage.upToDate);
        who = TestAccount(SignedIn(account));
        final settings = testSettings(
          const DeviceSettings(signedInBefore: true, language: 'ar'),
        );
        await pumpApp(tester, account: who, settings: settings);
        await finishLaunch(tester);
        end = () {
          settings.change((s) => s.copyWith(endedByServer: true));
          who.now(const SignedOut());
        };
        await tester.tap(byName('placeholder_out'));
      } else {
        final page = await pumpSignIn(
          tester,
          still: false,
          account: GettingReady(account),
        );
        who = page.account;
        end = page.endedByServer;
        await pumpFor(tester, 2000);
        await tester.ensureVisible(byName('ready_out_failed'));
        await tester.pump();
        await tester.tap(byName('ready_out_failed'));
      }
      await pumpFor(tester, 900);
      expect(byName('sign_out_message'), findsOneWidget);
      return (who, account, end);
    }

    Future<void> gaveWay(WidgetTester tester, TestAccount who) async {
      await pumpFor(tester, 3000);
      expect(byName('sign_out_message'), findsNothing);
      expect(find.byType(PlaceholderPage), findsNothing);
      expect(find.byType(PottedPlant), findsOneWidget);
      expect(PlantVoyage.underway.value, isNull);
      _expectSafety(tester);
      expect(who.outs, 0);
      expect(tester.takeException(), isNull);
    }

    for (final inApp in [false, true]) {
      final over = inApp ? 'a page of the app' : 'getting ready';

      testWidgets('over $over, while it asks', (tester) async {
        final (who, _, end) = await ask(tester, inApp: inApp);
        end();
        await gaveWay(tester, who);
      });

      testWidgets('over $over, while it falls asleep', (tester) async {
        final (who, _, end) = await ask(tester, inApp: inApp);
        await tester.tap(byName('sign_out_yes'));
        await pumpFor(tester, 200);
        end();
        await gaveWay(tester, who);
      });
    }

    testWidgets('while it saves', (tester) async {
      final (who, account, end) = await ask(tester, inApp: true, unsent: 2);
      await tester.tap(byName('sign_out_yes'));
      await pumpFor(tester, 200);
      expect(account.sync.tries, 1);
      end();
      await pumpFor(tester, 100);
      account.sync.left(0);
      await gaveWay(tester, who);
    });
  });
}
