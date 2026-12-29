import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/navigation/namaa_router.dart';
import 'package:namaa/app/theme/identity_tokens.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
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

Future<(SignInHost, SomeAccount)> _ready(
  WidgetTester tester, {
  TargetPlatform platform = mobile,
  Size? size,
  String language = 'ar',
  double textScale = 1,
  bool still = false,
  Brightness brightness = Brightness.light,
}) async {
  final account = SomeAccount()..sync.at(SyncStage.failing);
  final page = await pumpSignIn(
    tester,
    platform: platform,
    size: size,
    language: language,
    textScale: textScale,
    still: still,
    brightness: brightness,
    account: GettingReady(account),
  );
  await pumpFor(tester, 2000);
  return (page, account);
}

Future<void> _ask(WidgetTester tester) async {
  await tester.ensureVisible(byName('ready_out_failed'));
  await tester.pump();
  await tester.tap(byName('ready_out_failed'));
  await pumpFor(tester, 900);
}

/// Sets what the account has, and lets the question hear of it.
Future<void> _has(
  WidgetTester tester,
  SomeAccount account,
  int unsent,
  SyncStage stage,
) async {
  account.sync
    ..at(stage)
    ..left(unsent);
  await pumpFor(tester, 100);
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

/// Follows the plant for [ms]: never two of it, and never a jump.
Future<List<Rect>> _follow(WidgetTester tester, int ms) async {
  final places = <Rect>[_painter(tester).box];
  for (var i = 0; i < ms; i += 16) {
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.byType(PottedPlant).evaluate().length, 1, reason: 'at $i');
    final now = _painter(tester).box;
    expect(
      (now.center - places.last.center).distance,
      lessThan(60),
      reason: 'at $i: ${places.last} to $now',
    );
    expect((now.width - places.last.width).abs(), lessThan(20), reason: '$i');
    places.add(now);
  }
  return places;
}

/// From `layout.json`: the message, the plant, the top of the title and of the
/// sentence, the two buttons.
typedef _Places = ({
  List<double> message,
  List<double> plant,
  double title,
  List<double> sentence,
  List<double> main,
  List<double> second,
});

_Places _at(
  List<double> message,
  List<double> plant,
  double title,
  List<double> sentence,
  List<double> main,
  List<double> second,
) => (
  message: message,
  plant: plant,
  title: title,
  sentence: sentence,
  main: main,
  second: second,
);

/// Each size with nothing unsent and with something.
final _layout = <(TargetPlatform, Size, _Places, _Places)>[
  (
    mobile,
    const Size(390, 844),
    _at(
      [8, 410, 374, 410],
      [129, 442, 132, 132],
      582,
      [624, 28],
      [32, 676, 326, 56],
      [32, 740, 326, 56],
    ),
    _at(
      [8, 382, 374, 438],
      [129, 414, 132, 132],
      554,
      [596, 56],
      [32, 676, 326, 56],
      [32, 740, 326, 56],
    ),
  ),
  (
    mobile,
    const Size(360, 640),
    _at(
      [8, 178, 344, 438],
      [114, 210, 132, 132],
      350,
      [392, 56],
      [32, 472, 296, 56],
      [32, 536, 296, 56],
    ),
    _at(
      [8, 178, 344, 438],
      [114, 210, 132, 132],
      350,
      [392, 56],
      [32, 472, 296, 56],
      [32, 536, 296, 56],
    ),
  ),
  (
    mobile,
    const Size(430, 932),
    _at(
      [8, 498, 414, 410],
      [149, 530, 132, 132],
      670,
      [712, 28],
      [32, 764, 366, 56],
      [32, 828, 366, 56],
    ),
    _at(
      [8, 470, 414, 438],
      [149, 502, 132, 132],
      642,
      [684, 56],
      [32, 764, 366, 56],
      [32, 828, 366, 56],
    ),
  ),
  for (final (size, dx, dy) in [
    (const Size(1280, 800), 0.0, 0.0),
    (const Size(1920, 936), 320.0, 68.0),
    (const Size(880, 600), -200.0, -100.0),
  ])
    (
      desktop,
      size,
      _at(
        [430 + dx, 286 + dy, 420, 228],
        [454 + dx, 310 + dy, 124, 124],
        333 + dy,
        [367 + dy, 44],
        [454 + dx, 454 + dy, 96.5, 36],
        [558.5 + dx, 454 + dy, 62.8, 36],
      ),
      _at(
        [430 + dx, 286 + dy, 420, 228],
        [454 + dx, 310 + dy, 124, 124],
        322 + dy,
        [356 + dy, 66],
        [454 + dx, 454 + dy, 96.5, 36],
        [558.5 + dx, 454 + dy, 62.8, 36],
      ),
    ),
];

void main() {
  setUpAll(loadRealFonts);

  group('the places', () {
    Future<void> check(
      WidgetTester tester,
      TargetPlatform platform,
      Size size,
      _Places at, {
      required bool unsent,
    }) async {
      final what = '$size ${unsent ? 'unsent' : 'saved'}';
      near(rectOf(tester, 'sign_out_message'), at.message, '$what message');
      near(_painter(tester).box, at.plant, '$what plant');
      final title = tester.getRect(find.text(_ar.signOutTitle));
      expect(title.top, closeTo(at.title, 1.5), reason: '$what title');
      final line = rectOf(tester, 'sign_out_line');
      expect(line.top, closeTo(at.sentence[0], 1.5), reason: '$what line');
      expect(line.height, closeTo(at.sentence[1], 1.5), reason: '$what line');
      near(rectOf(tester, 'sign_out_yes'), at.main, '$what yes');
      near(rectOf(tester, 'sign_out_stay'), at.second, '$what stay');
    }

    for (final (platform, size, saved, unsent) in _layout) {
      testWidgets('$size', (tester) async {
        final (_, account) = await _ready(
          tester,
          platform: platform,
          size: size,
        );
        await _ask(tester);
        await check(tester, platform, size, saved, unsent: false);
        await _has(tester, account, 2, SyncStage.working);
        await check(tester, platform, size, unsent, unsent: true);
      });
    }

    for (final (platform, size) in [
      (mobile, const Size(390, 844)),
      (desktop, const Size(1280, 800)),
    ]) {
      testWidgets('$size in English', (tester) async {
        final (_, account) = await _ready(
          tester,
          platform: platform,
          size: size,
          language: 'en',
        );
        await _ask(tester);
        await _has(tester, account, 2, SyncStage.working);
        final message = rectOf(tester, 'sign_out_message');
        final plant = _painter(tester).box;
        expect(find.text(_en.signOutSavesFirst(2)), findsOneWidget);
        if (platform == mobile) {
          expect(plant.center.dx, closeTo(message.center.dx, 1.5));
          expect(message.bottom, closeTo(size.height - 24, 1.5));
        } else {
          expect(message.width, closeTo(420, 1.5));
          expect(plant.right, closeTo(message.right - 24, 1.5));
        }
      });
    }

    for (final (platform, size) in [
      (mobile, const Size(360, 640)),
      (desktop, const Size(880, 600)),
    ]) {
      testWidgets('large text fits at $size', (tester) async {
        final (_, account) = await _ready(
          tester,
          platform: platform,
          size: size,
          textScale: 2,
        );
        await _ask(tester);
        await _has(tester, account, 14, SyncStage.waiting);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('the plant of getting ready goes into the question, and back', (
    tester,
  ) async {
    await _ready(tester);
    final before = _painter(tester).box;
    await tester.tap(byName('ready_out_failed'));
    await tester.pump();
    final in_ = await _follow(tester, 900);
    expect(in_.first.width, closeTo(200, 1.5));
    expect(in_.last.width, closeTo(132, 1.5));
    expect(motionOf(tester).loaderAt, isNull);
    await tester.tap(byName('sign_out_stay'));
    await tester.pump();
    final back = await _follow(tester, 800);
    expect(back.last.center, before.center);
    expect(back.last.width, before.width);
    expect(PlantVoyage.underway.value, isNull);
  });

  for (final (platform, size) in [
    (mobile, const Size(390, 844)),
    (desktop, const Size(1280, 800)),
  ]) {
    testWidgets('one plant goes to signing in, and arrives asleep ($size)', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      final (page, _) = await _ready(tester, platform: platform, size: size);
      await _ask(tester);
      haptics.clear();
      await tester.tap(byName('sign_out_yes'));
      await tester.pump();
      final asleep = await _follow(tester, 880);
      expect(asleep.last, asleep.first);
      expect(page.account.outs, 0);
      expect(find.text(_ar.signOutBusy), findsOneWidget);
      final way = await _follow(tester, 1600);
      expect(page.account.outs, 1);
      expect(PlantVoyage.underway.value, isNull);
      expect(find.text(_ar.signInText), findsOneWidget);
      expect(find.text(_ar.signOutTitle), findsNothing);
      expect(way.last, way[way.length - 2]);
      expect(motionOf(tester).pose.small, greaterThan(40));
      expect(
        haptics,
        platform == mobile ? ['lightImpact', 'lightImpact'] : isEmpty,
      );
      for (final field in const ['field_email', 'field_password']) {
        expect(
          tester.widget<TextField>(inputOf(field)).controller!.text,
          isEmpty,
        );
      }
    });
  }

  testWidgets('a drop falls for each thing, and all saved is felt', (
    tester,
  ) async {
    final haptics = recordHaptics(tester);
    final (page, account) = await _ready(tester);
    await _ask(tester);
    await _has(tester, account, 2, SyncStage.working);
    haptics.clear();
    await tester.tap(byName('sign_out_yes'));
    await pumpFor(tester, 340);
    expect(motionOf(tester).poured, isNotNull);
    expect(find.text(_ar.signOutSaving(2)), findsOneWidget);
    await pumpFor(tester, 500);
    expect(haptics, ['lightImpact']);
    account.sync.left(0);
    await pumpFor(tester, 1200);
    expect(find.textContaining(_ar.signOutAllSaved), findsOneWidget);
    expect(haptics, contains('successNotification'));
    // Nothing can be pressed now.
    await tester.tap(byName('sign_out_stay'));
    await pumpFor(tester, 4000);
    expect(page.account.outs, 1);
  });

  testWidgets('Stay stops the saving', (tester) async {
    final (page, account) = await _ready(tester);
    await _ask(tester);
    await _has(tester, account, 2, SyncStage.working);
    await tester.tap(byName('sign_out_yes'));
    await pumpFor(tester, 300);
    await tester.tap(byName('sign_out_stay'));
    await pumpFor(tester, 5000);
    expect(find.text(_ar.signOutTitle), findsNothing);
    expect(page.account.outs, 0);
  });

  testWidgets('a failure brings the question back to "Sign out"', (
    tester,
  ) async {
    final haptics = recordHaptics(tester);
    final (_, account) = await _ready(tester);
    await _ask(tester);
    await _has(tester, account, 14, SyncStage.working);
    await tester.tap(byName('sign_out_yes'));
    await pumpFor(tester, 300);
    haptics.clear();
    await _has(tester, account, 14, SyncStage.waiting);
    expect(find.text(_ar.signOutOffline(14)), findsOneWidget);
    expect(haptics, contains('errorNotification'));
    expect(
      tester.widget<NamaaButton>(byName('sign_out_yes')).status,
      NamaaButtonStatus.idle,
    );
  });

  testWidgets('the mouse over "Sign out" makes it drowsy', (tester) async {
    await _ready(tester, platform: desktop);
    await _ask(tester);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(rectOf(tester, 'sign_out_yes').center);
    await tester.pump();
    expect(PlantVoyage.underway.value!.sleep, 0.3);
    await mouse.moveTo(Offset.zero);
    await tester.pump();
    expect(PlantVoyage.underway.value!.sleep, 0);
    await mouse.removePointer();
  });

  testWidgets('the pot wears its colors for glass in the question', (
    tester,
  ) async {
    await _ready(tester);
    expect(_painter(tester).glass, 0);
    await _ask(tester);
    expect(_painter(tester).glass, 1);
    expect(PotColors.light.onGlass.face, const Color(0xFFDADADA));
    expect(PotColors.dark.onGlass.side, const Color(0xFF4C4C4C));
  });

  testWidgets('keys: Enter, Tab, Esc, and the focus goes back', (tester) async {
    final (page, _) = await _ready(tester, platform: desktop);
    final opener = Focus.of(tester.element(find.text(_ar.signOutButton).last))
      ..requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await pumpFor(tester, 900);
    expect(find.text(_ar.signOutTitle), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await pumpFor(tester, 900);
    expect(find.text(_ar.signOutTitle), findsNothing);
    expect(opener.hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await pumpFor(tester, 900);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await pumpFor(tester, 900);
    expect(find.text(_ar.signOutTitle), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await pumpFor(tester, 900);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await pumpFor(tester, 3000);
    expect(page.account.outs, 1);
  });

  testWidgets('the line is told, and the plant is not', (tester) async {
    final semantics = tester.ensureSemantics();
    await _ready(tester);
    await _ask(tester);
    expect(
      tester.getSemantics(find.text(_ar.signOutSaved)),
      matchesSemantics(label: _ar.signOutSaved, isLiveRegion: true),
    );
    semantics.dispose();
  });

  testWidgets('without motion everything is in place at once', (tester) async {
    final (page, account) = await _ready(tester, still: true);
    await tester.tap(byName('ready_out_failed'));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    near(_painter(tester).box, [129, 442, 132, 132], 'plant');
    await _has(tester, account, 1, SyncStage.working);
    near(_painter(tester).box, [129, 414, 132, 132], 'plant');
    await tester.tap(byName('sign_out_yes'));
    await pumpFor(tester, 400);
    expect(motionOf(tester).poured, isNull);
    account.sync.left(0);
    await pumpFor(tester, 1600);
    expect(page.account.outs, 1);
    await pumpFor(tester, 100);
    expect(PlantVoyage.underway.value, isNull);
    expect(find.byType(PottedPlant), findsOneWidget);
  });

  testWidgets('data that arrives during the question waits for "Stay"', (
    tester,
  ) async {
    final (page, account) = await _ready(tester);
    await _ask(tester);
    page.account.now(SignedIn(account));
    await pumpFor(tester, 1500);
    expect(page.ins, 0);
    await tester.tap(byName('sign_out_stay'));
    await pumpFor(tester, 900);
    expect(page.ins, 1);
  });

  group('from the temporary page', () {
    Future<(GoRouter, TestAccount)> open(WidgetTester tester) async {
      final account = TestAccount(SignedIn(SomeAccount()));
      final router = await pumpApp(
        tester,
        account: account,
        settings: testSettings(const DeviceSettings(signedInBefore: true)),
      );
      await finishLaunch(tester);
      expect(placeOf(router), NamaaRoutes.today);
      await tester.tap(byName('placeholder_out'));
      return (router, account);
    }

    testWidgets('the plant comes with the message, and goes with it', (
      tester,
    ) async {
      await open(tester);
      await pumpFor(tester, 900);
      expect(find.byType(PottedPlant), findsOneWidget);
      expect(motionOf(tester).size, closeTo(1, 0.01));
      expect(motionOf(tester).pose.small, lessThan(20));
      await tester.tap(byName('sign_out_stay'));
      await pumpFor(tester, 900);
      expect(find.byType(PottedPlant), findsNothing);
      expect(PlantVoyage.underway.value, isNull);
    });

    testWidgets('signing out arrives at signing in, asleep', (tester) async {
      final (router, account) = await open(tester);
      await pumpFor(tester, 900);
      await tester.tap(byName('sign_out_yes'));
      await tester.pump();
      await _follow(tester, 2400);
      expect(account.outs, 1);
      expect(placeOf(router), NamaaRoutes.signIn);
      expect(PlantVoyage.underway.value, isNull);
      expect(motionOf(tester).pose.small, greaterThan(40));
    });
  });
}
