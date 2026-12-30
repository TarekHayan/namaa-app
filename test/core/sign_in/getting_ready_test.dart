import 'dart:async';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/navigation/namaa_router.dart';
import 'package:namaa/app/navigation/placeholder_page.dart';
import 'package:namaa/app/theme/identity_tokens.dart';
import 'package:namaa/app/widgets/namaa_loader.dart';
import 'package:namaa/app/widgets/namaa_spread.dart';
import 'package:namaa/core/sign_in/potted_plant.dart';
import 'package:namaa/core/sign_in/sign_in_page.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/sync/sync_cubit.dart';
import 'package:namaa/l10n/namaa_strings_ar.dart';
import 'package:namaa/l10n/namaa_strings_en.dart';

import '../../support/app_host.dart';
import '../../support/namaa_host.dart';
import '../../support/real_fonts.dart';
import '../../support/test_senses.dart';
import 'sign_in_host.dart';

final _ar = NamaaStringsAr(), _en = NamaaStringsEn();

/// Opens the page on an account that is getting ready.
Future<(SignInHost, SomeAccount)> _open(
  WidgetTester tester, {
  TargetPlatform platform = mobile,
  Size? size,
  String language = 'ar',
  double textScale = 1,
  bool still = false,
  SyncStage stage = SyncStage.working,
}) async {
  final account = SomeAccount()..sync.at(stage);
  final page = await pumpSignIn(
    tester,
    platform: platform,
    size: size,
    language: language,
    textScale: textScale,
    still: still,
    account: GettingReady(account),
  );
  await pumpFor(tester, 1000);
  return (page, account);
}

PottedPlantPainter _painter(WidgetTester tester) =>
    tester
            .widget<CustomPaint>(
              find.descendant(
                of: find.byType(PottedPlant),
                matching: find.byType(CustomPaint),
              ),
            )
            .painter!
        as PottedPlantPainter;

/// The group that shows, or none.
String? _shown(WidgetTester tester) {
  for (final group in const ['ready', 'offline', 'failed']) {
    final rise = find.ancestor(
      of: byName('ready_$group'),
      matching: find.byType(IgnorePointer),
    );
    if (!tester.widget<IgnorePointer>(rise.first).ignoring) return group;
  }
  return null;
}

/// From `layout.json`: the plant, the title, the sentence, the two buttons
/// (top, height, and width on the phone), and the language.
const _layout = [
  (
    mobile,
    Size(390, 844),
    [95.0, 202.0, 200.0],
    [426.0, 40.0],
    [470.0, 28.0],
    [522.0, 586.0, 56.0],
    [24.0, 12.0, 112.0, 48.0],
  ),
  (
    mobile,
    Size(360, 640),
    [80.0, 100.0, 200.0],
    [324.0, 40.0],
    [368.0, 28.0],
    [420.0, 484.0, 56.0],
    [24.0, 12.0, 112.0, 48.0],
  ),
  (
    mobile,
    Size(430, 932),
    [115.0, 246.0, 200.0],
    [470.0, 40.0],
    [514.0, 28.0],
    [566.0, 630.0, 56.0],
    [24.0, 12.0, 112.0, 48.0],
  ),
  (
    desktop,
    Size(1280, 800),
    [490.0, 156.0, 300.0],
    [480.0, 58.0],
    [542.0, 30.0],
    [596.0, 596.0, 48.0],
    [24.0, 16.0, 102.0, 36.0],
  ),
  (
    desktop,
    Size(1920, 936),
    [810.0, 217.0, 300.0],
    [541.0, 68.0],
    [613.0, 34.0],
    [671.0, 671.0, 48.0],
    [24.0, 16.0, 102.0, 36.0],
  ),
  (
    desktop,
    Size(880, 600),
    [290.0, 61.0, 300.0],
    [385.0, 50.0],
    [439.0, 28.0],
    [491.0, 491.0, 48.0],
    [24.0, 16.0, 102.0, 36.0],
  ),
];

void main() {
  setUpAll(loadRealFonts);

  testWidgets('the language button asks the account', (tester) async {
    final (page, _) = await _open(tester);
    await pumpFor(tester, 600);
    await tester.tap(byName('language_button'));
    await tester.pump();
    expect(page.account.languages, ['en']);
  });

  group('the places', () {
    Future<void> check(
      WidgetTester tester,
      (
        TargetPlatform,
        Size,
        List<double>,
        List<double>,
        List<double>,
        List<double>,
        List<double>,
      )
      at, {
      String language = 'ar',
    }) async {
      final (platform, size, plant, title, sentence, buttons, button) = at;
      final english = language == 'en';
      await _open(
        tester,
        platform: platform,
        size: size,
        language: language,
        still: true,
        stage: SyncStage.waiting,
      );
      final box = _painter(tester).box;
      expect(box.left, closeTo(plant[0], 1.5));
      expect(box.width, closeTo(plant[2], 1.5));
      // A sentence in English may take two lines, which moves all of it up.
      if (!english) {
        expect(box.top, closeTo(plant[1], 1.5));
        for (final (key, place) in [
          ('ready_title_offline', title),
          ('ready_text_offline', sentence),
        ]) {
          final at = rectOf(tester, key);
          expect(at.top, closeTo(place[0], 1.5), reason: key);
          expect(at.height, closeTo(place[1], 1.5), reason: key);
          expect(at.center.dx, closeTo(size.width / 2, 1.5), reason: key);
        }
      }
      final main = rectOf(tester, 'ready_again_offline');
      final second = rectOf(tester, 'ready_out_offline');
      expect(main.height, closeTo(buttons[2], 1.5));
      expect(second.height, closeTo(buttons[2], 1.5));
      if (!english) {
        expect(main.top, closeTo(buttons[0], 1.5));
        expect(second.top, closeTo(buttons[1], 1.5));
      }
      if (platform == mobile) {
        expect(main.width, closeTo(240, 1.5));
        expect(second.width, closeTo(240, 1.5));
        expect(main.center.dx, closeTo(size.width / 2, 1.5));
      } else {
        expect(second.top, main.top);
        // The main one first.
        expect(
          english ? second.left - main.right : main.left - second.right,
          8,
        );
        expect(
          main.expandToInclude(second).center.dx,
          closeTo(size.width / 2, 1.5),
        );
      }
      final (x, y, h) = (button[0], button[1], button[3]);
      final shown = rectOf(tester, 'language_button');
      expect(shown.top, closeTo(y, 1.5));
      expect(shown.height, closeTo(h, 1.5));
      expect(english ? size.width - shown.right : shown.left, closeTo(x, 1.5));
      // The button of Welcome is as wide as its word.
      expect(tester.takeException(), isNull);
    }

    for (final at in _layout) {
      testWidgets(
        'at ${at.$2.width.toInt()} by ${at.$2.height.toInt()}',
        (tester) => check(tester, at),
      );
    }

    for (final at in [_layout[0], _layout[3]]) {
      testWidgets(
        'in English on ${at.$1.name}',
        (tester) => check(tester, at, language: 'en'),
      );
    }

    for (final (platform, size) in const [
      (mobile, Size(360, 640)),
      (desktop, Size(880, 600)),
    ]) {
      testWidgets('nothing overflows with large text on ${platform.name}', (
        tester,
      ) async {
        for (final language in const ['ar', 'en']) {
          final (_, account) = await _open(
            tester,
            platform: platform,
            size: size,
            language: language,
            textScale: 3,
            still: true,
            stage: SyncStage.failing,
          );
          await tester.ensureVisible(byName('ready_out_failed'));
          await tester.pump();
          await tester.tap(byName('ready_again_failed'));
          expect(account.sync.tries, 1);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        }
      });
    }
  });

  group('the groups', () {
    testWidgets('follow the synchronization', (tester) async {
      final (_, account) = await _open(tester);
      for (final (stage, group) in const [
        (SyncStage.upToDate, 'ready'),
        (SyncStage.waiting, 'offline'),
        (SyncStage.failing, 'failed'),
        (SyncStage.working, 'ready'),
        (SyncStage.signInAgain, 'failed'),
        (SyncStage.refused, 'ready'),
      ]) {
        account.sync.at(stage);
        await pumpFor(tester, 100);
        expect(_shown(tester), group, reason: stage.name);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('say their words', (tester) async {
      await _open(tester, language: 'en');
      for (final words in [
        _en.readyTitle,
        _en.readyText,
        _en.readyOfflineTitle,
        _en.readyOfflineText,
        _en.readyOfflineTry,
        _en.readyFailedTitle,
        _en.readyFailedText,
        _en.readyFailedTry,
      ]) {
        expect(find.text(words), findsOneWidget);
      }
      expect(find.text(_en.signOutButton), findsNWidgets(2));
    });

    testWidgets('only the one that shows is read, as a live region', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final (_, account) = await _open(tester);
      final words = find.semantics.byLabel(
        RegExp(RegExp.escape(_ar.readyTitle)),
      );
      expect(words, findsOne);
      expect(
        words.evaluate().single.getSemanticsData().flagsCollection.isLiveRegion,
        isTrue,
      );
      expect(find.semantics.byLabel(_ar.signOutButton), findsNothing);
      account.sync.at(SyncStage.waiting);
      await pumpFor(tester, 1000);
      expect(words, findsNothing);
      expect(find.semantics.byLabel(_ar.signOutButton), findsOne);
      semantics.dispose();
    });

    testWidgets('trying now asks the synchronization', (tester) async {
      final (_, account) = await _open(tester, stage: SyncStage.waiting);
      await tester.tap(byName('ready_again_offline'));
      await pumpFor(tester, 100);
      expect(account.sync.tries, 1);
      expect(_shown(tester), 'ready');
    });

    testWidgets('a connection that comes back tries at once', (tester) async {
      final senses = TestSenses(tester);
      final (_, account) = await _open(tester, stage: SyncStage.waiting);
      senses.connect(true);
      await pumpFor(tester, 100);
      expect(account.sync.tries, 1);
      // Only while there is no internet.
      account.sync.at(SyncStage.failing);
      await pumpFor(tester, 100);
      senses
        ..connect(false)
        ..connect(true);
      await pumpFor(tester, 100);
      expect(account.sync.tries, 1);
    });
  });

  group('the plant', () {
    testWidgets('the app starts with the loader, on the whole plant', (
      tester,
    ) async {
      final account = SomeAccount();
      await pumpSignIn(tester, still: false, account: GettingReady(account));
      expect(motionOf(tester).loaderAt, 0);
      await pumpFor(tester, 200);
      expect(motionOf(tester).loaderAt, greaterThan(100));
      expect(_shown(tester), 'ready');
    });

    test('the loader begins where its mark is whole', () async {
      Future<List<int>> picture(double at, {required bool still}) async {
        final recorder = PictureRecorder();
        NamaaMarkPainter(
          animation: AlwaysStoppedAnimation(at),
          still: still,
          fades: true,
          upper: const Color(0xFF777777),
          lower: const Color(0xFF000000),
        ).paint(Canvas(recorder), const Size.square(100));
        final image = await recorder.endRecording().toImage(100, 100);
        return (await image.toByteData())!.buffer.asUint8List();
      }

      final from =
          IdentityMotion.whole.inMilliseconds /
          IdentityMotion.cycle.inMilliseconds;
      expect(await picture(from, still: false), await picture(0, still: true));
    });

    testWidgets('trouble stops the loader: smaller, pushed, and felt', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      final (_, account) = await _open(tester);
      expect(motionOf(tester).loaderAt, isNotNull);
      haptics.clear();
      account.sync.at(SyncStage.waiting);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      expect(haptics, ['errorNotification']);
      expect(motionOf(tester).loaderAt, isNull);
      expect(motionOf(tester).growth, 0.6);
      // It was whole when the loader left.
      expect(motionOf(tester).size, greaterThan(0.9));
      await pumpFor(tester, 2000);
      expect(motionOf(tester).size, closeTo(0.27 + 0.73 * 0.6, 0.02));

      // Trying again grows it back, and then the loader begins.
      await tester.tap(byName('ready_again_offline'));
      await pumpFor(tester, 600);
      expect(motionOf(tester).loaderAt, isNull);
      await pumpFor(tester, 400);
      expect(motionOf(tester).loaderAt, isNotNull);
      expect(motionOf(tester).size, closeTo(1, 0.02));
    });

    testWidgets('is not to be touched while the loader runs', (tester) async {
      final haptics = recordHaptics(tester);
      await _open(tester);
      haptics.clear();
      await tester.tap(byName('plant_box'));
      expect(haptics, isEmpty);
    });

    testWidgets('with less motion it only changes its pose', (tester) async {
      final (_, account) = await _open(tester, still: true);
      expect(motionOf(tester).loaderAt, 0);
      expect(tester.hasRunningAnimations, isFalse);
      account.sync.at(SyncStage.waiting);
      await tester.pump();
      await tester.pump();
      expect(motionOf(tester).loaderAt, isNull);
      expect(motionOf(tester).size, closeTo(0.27 + 0.73 * 0.6, 0.001));
    });
  });

  group('arriving from a code', () {
    /// Types a right code, up to the moment the drop leaves.
    Future<(SignInHost, SomeAccount)> drop(WidgetTester tester) async {
      final account = SomeAccount();
      final page = await pumpSignIn(tester, still: false);
      page.account.codeOpens = GettingReady(account);
      await pumpFor(tester, 2000);
      await makeAccount(tester);
      await pumpFor(tester, 1200);
      await tester.enterText(byName('field_code'), '123456');
      await tester.pump();
      for (var i = 0; i < 100 && motionOf(tester).dropFrom == null; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(motionOf(tester).dropFrom, isNotNull);
      return (page, account);
    }

    testWidgets('no words until it lands, the loader at 1500', (tester) async {
      await drop(tester);
      await pumpFor(tester, 700);
      expect(_shown(tester), isNull);
      await pumpFor(tester, 80);
      expect(_shown(tester), 'ready');
      await pumpFor(tester, 640);
      expect(motionOf(tester).loaderAt, isNull);
      await pumpFor(tester, 120);
      expect(motionOf(tester).loaderAt, isNotNull);
    });

    testWidgets('trouble waits until it has landed', (tester) async {
      final (_, account) = await drop(tester);
      account.sync.at(SyncStage.failing);
      await pumpFor(tester, 1100);
      expect(_shown(tester), 'ready');
      await pumpFor(tester, 160);
      expect(_shown(tester), 'failed');
      await pumpFor(tester, 600);
      expect(motionOf(tester).loaderAt, isNull);
    });

    testWidgets('data that is early waits for the landing only', (
      tester,
    ) async {
      final (page, account) = await drop(tester);
      await pumpFor(tester, 200);
      page.account.now(SignedIn(account));
      await pumpFor(tester, 940);
      expect(page.ins, 0);
      await pumpFor(tester, 100);
      expect(page.ins, 1);
    });

    testWidgets('data that is late opens at once, from the plant', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      final (page, account) = await drop(tester);
      await pumpFor(tester, 3000);
      expect(page.ins, 0);
      haptics.clear();
      page.account.now(SignedIn(account));
      await tester.pump();
      await tester.pump();
      expect(page.ins, 1);
      expect(haptics, ['successNotification']);
      expect(page.from, _painter(tester).box.center);
    });
  });

  group('arriving from signing in', () {
    Future<(SignInHost, SomeAccount)> enter(WidgetTester tester) async {
      final account = SomeAccount();
      final page = await pumpSignIn(tester, still: false, signedInBefore: true);
      await pumpFor(tester, 2000);
      await tester.enterText(inputOf('field_email'), 'nour@mail.com');
      await tester.enterText(inputOf('field_password'), 'namaa#2026');
      await tester.pump();
      final answer = Completer<void>();
      page.account.signInHold = answer;
      await tester.ensureVisible(byName('main_button'));
      await tester.pump();
      await tester.tap(byName('main_button'));
      await tester.pump();
      // As the real account does: it changes before it answers.
      page.account.now(GettingReady(account));
      await tester.pump();
      expect(find.text(_ar.signInText), findsOneWidget);
      answer.complete();
      await tester.pump();
      await tester.pump();
      return (page, account);
    }

    testWidgets('words at once, and the loader at 900', (tester) async {
      await enter(tester);
      await pumpFor(tester, 40);
      expect(_shown(tester), 'ready');
      await pumpFor(tester, 820);
      expect(motionOf(tester).loaderAt, isNull);
      await pumpFor(tester, 80);
      expect(motionOf(tester).loaderAt, isNotNull);
    });

    testWidgets('data that is early waits for the travel only', (tester) async {
      final (page, account) = await enter(tester);
      await pumpFor(tester, 100);
      page.account.now(SignedIn(account));
      await pumpFor(tester, 500);
      expect(page.ins, 0);
      await pumpFor(tester, 80);
      expect(page.ins, 1);
    });
  });

  testWidgets('signing out goes to signing in, empty, with the plant asleep', (
    tester,
  ) async {
    final (page, _) = await _open(tester, stage: SyncStage.failing);
    await tester.tap(byName('ready_out_failed'));
    await pumpFor(tester, 800);
    await tester.tap(byName('sign_out_yes'));
    await pumpFor(tester, 3000);
    expect(page.account.outs, 1);
    expect(find.text(_ar.signInText), findsOneWidget);
    for (final field in const ['field_email', 'field_password']) {
      expect(
        tester.widget<TextField>(inputOf(field)).controller!.text,
        isEmpty,
      );
    }
    expect(motionOf(tester).pose.small, greaterThan(40));
    expect(motionOf(tester).loaderAt, isNull);
    expect(page.ins, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an account that leaves by another way stops the loader', (
    tester,
  ) async {
    final (page, _) = await _open(tester);
    expect(motionOf(tester).loaderAt, isNotNull);
    page.account.now(const SignedOut());
    await pumpFor(tester, 1000);
    expect(motionOf(tester).loaderAt, isNull);
    expect(find.text(_ar.signInText), findsOneWidget);
  });

  group('in the app', () {
    testWidgets('opens as a circle from the plant, over the page', (
      tester,
    ) async {
      final account = SomeAccount();
      final who = TestAccount(GettingReady(account));
      final router = await pumpApp(tester, account: who);
      await finishLaunch(tester);
      expect(find.byType(PlaceholderPage), findsNothing);
      expect(account.places, 0);
      final middle = _painter(tester).box.center;

      who.now(SignedIn(account));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(placeOf(router), NamaaRoutes.today);
      expect(tester.widget<NamaaSpread>(find.byType(NamaaSpread)).from, middle);
      expect(find.byType(SignInPage), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      expect(find.byType(SignInPage), findsNothing);
      expect(account.places, 1);
    });

    testWidgets('opens at once with less motion', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final account = SomeAccount();
      final who = TestAccount(GettingReady(account));
      await pumpApp(tester, account: who);
      await finishLaunch(tester);
      who.now(SignedIn(account));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.byType(PlaceholderPage), findsOneWidget);
      expect(find.byType(SignInPage), findsNothing);
    });

    testWidgets('a normal start fades, with no circle', (tester) async {
      await pumpApp(tester, account: TestAccount(SignedIn(SomeAccount())));
      await finishLaunch(tester);
      expect(find.byType(NamaaSpread), findsNothing);
    });
  });
}
