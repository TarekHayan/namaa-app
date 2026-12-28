import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/navigation/namaa_router.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_window.dart';
import 'package:namaa/core/sign_in/potted_plant.dart';
import 'package:namaa/core/welcome/logic/welcome_cubit.dart';
import 'package:namaa/core/welcome/logic/welcome_state.dart';
import 'package:namaa/core/welcome/stage/welcome_scope.dart';
import 'package:namaa/core/welcome/stage/welcome_tile.dart';
import 'package:namaa/core/welcome/stage/welcome_warm_up.dart';
import 'package:namaa/core/welcome/stage/welcome_words.dart';
import 'package:namaa/foundation/settings/device_settings.dart';
import 'package:namaa/foundation/settings/device_settings_cubit.dart';
import 'package:namaa/l10n/namaa_strings_ar.dart';
import 'package:namaa/l10n/namaa_strings_en.dart';

import '../../support/app_host.dart';
import '../../support/real_fonts.dart';
import '../../support/test_senses.dart';

final ar = NamaaStringsAr();
final en = NamaaStringsEn();

/// Welcome on a new device, as the whole app shows it.
class Story {
  Story(this.tester, this.router, this.settings, this.senses);

  final WidgetTester tester;
  final GoRouter router;
  final DeviceSettingsCubit settings;
  final TestSenses senses;

  static Future<Story> open(
    WidgetTester tester, {
    TargetPlatform on = TargetPlatform.iOS,
    Size? size,
    String language = 'ar',
    double textScale = 1,
    bool still = false,
    int? wait,
  }) async {
    final mobile = on == TargetPlatform.iOS || on == TargetPlatform.android;
    tester.view
      ..physicalSize =
          size ?? (mobile ? const Size(390, 844) : const Size(1280, 800))
      ..devicePixelRatio = 1;
    tester.platformDispatcher
      ..textScaleFactorTestValue = textScale
      ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
        disableAnimations: still,
      );
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final settings = testSettings(DeviceSettings(language: language), true);
    final senses = TestSenses(tester);
    final router = await pumpApp(tester, settings: settings, senses: senses);
    final story = Story(tester, router, settings, senses);
    await story.wait(wait ?? (still ? 100 : 3600));
    return story;
  }

  WelcomeParts get parts =>
      tester.widget<WelcomeScope>(find.byType(WelcomeScope)).parts;
  WelcomeCubit get cubit => parts.cubit;
  WelcomeState get now => cubit.state;

  Future<void> wait(int ms) async {
    for (var t = 0; t < ms; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> scene(WelcomeScene scene) async {
    for (var i = 0; i < 12 && now.scene != scene; i++) {
      cubit.open(scene);
    }
    await wait(1200);
  }

  Finder piece(WelcomePiece piece) => find.byWidgetPredicate(
    (widget) =>
        widget is WelcomeTile && widget.piece == piece && !widget.second,
  );

  Offset middleOf(WelcomePiece piece) => parts.stageBox!.localToGlobal(
    parts.world.pieces[piece]!.pose.rect.center,
  );

  Offset placeOf(WelcomePiece piece) =>
      parts.stageBox!.localToGlobal(parts.world.plan.inPlace(piece).center);
}

void main() {
  setUpAll(loadRealFonts);

  const systems = {TargetPlatform.iOS, TargetPlatform.windows};

  group('a computer', () {
    testWidgets('prepares its effects while the story opens', (tester) async {
      final story = await Story.open(
        tester,
        on: TargetPlatform.windows,
        wait: 100,
      );
      expect(find.byType(WelcomeWarmUp), findsOneWidget);

      await story.wait(4500);
      expect(find.byType(WelcomeWarmUp), findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

    testWidgets('and a phone has nothing to prepare', (tester) async {
      await Story.open(tester, wait: 100);
      expect(find.byType(WelcomeWarmUp), findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    test('blurs the words only by what it prepared', () {
      final prepared = {for (var step = 0; step < 12; step++) (step + 1) / 2};
      final used = {for (var i = 0; i < 1000; i++) welcomeBlur(i / 1000)};
      expect(used, prepared);
    });
  });

  group('fits', () {
    for (final (name, on, size) in [
      ('a phone', TargetPlatform.iOS, const Size(390, 844)),
      ('a small phone', TargetPlatform.android, const Size(320, 568)),
      ('a tablet on its side', TargetPlatform.iOS, const Size(1180, 820)),
      ('a computer', TargetPlatform.windows, const Size(1280, 800)),
      ('the smallest window', TargetPlatform.windows, const Size(880, 600)),
    ]) {
      for (final language in ['ar', 'en']) {
        for (final scale in [1.0, 2.0]) {
          testWidgets('$name in $language, words at $scale', (tester) async {
            final story = await Story.open(
              tester,
              on: on,
              size: size,
              language: language,
              textScale: scale,
            );
            for (final scene in WelcomeScene.values) {
              await story.scene(scene);
              expect(story.now.scene, scene);
              expect(tester.takeException(), isNull, reason: scene.name);
            }
          }, variant: TargetPlatformVariant.only(on));
        }
      }
    }
  });

  group('on the phone', () {
    final phone = TargetPlatformVariant.only(TargetPlatform.iOS);

    testWidgets('touching the plant twice does the first scene', (
      tester,
    ) async {
      final story = await Story.open(tester);
      final plant = story.parts.stageBox!.localToGlobal(
        story.parts.world.plan.center,
      );
      await tester.tapAt(plant);
      await story.wait(100);
      expect(story.now.pokes, 1);
      expect(story.now.done, isFalse);
      await tester.tapAt(plant);
      await story.wait(1500);
      expect(story.now.done, isTrue);
      await tester.tap(find.widgetWithText(NamaaButton, ar.welcomeContinue));
      await story.wait(100);
      expect(story.now.scene, WelcomeScene.pieces);
    }, variant: phone);

    testWidgets('a finger puts the pieces it goes over in place', (
      tester,
    ) async {
      final story = await Story.open(tester);
      await story.scene(WelcomeScene.pieces);
      final finger = await tester.startGesture(
        story.middleOf(WelcomePiece.dates),
      );
      expect(story.now.loose, isNot(contains(WelcomePiece.dates)));
      await finger.moveTo(story.middleOf(WelcomePiece.reading));
      expect(story.now.loose, isNot(contains(WelcomePiece.reading)));
      await finger.moveBy(const Offset(120, 0));
      await finger.up();
      expect(story.now.scene, WelcomeScene.pieces);
    }, variant: phone);

    testWidgets('a swipe goes on as the language reads', (tester) async {
      final story = await Story.open(tester);
      await story.scene(WelcomeScene.choose);
      const below = Offset(195, 640);
      await tester.flingFrom(below, const Offset(-120, 0), 900);
      await story.wait(100);
      expect(story.now.scene, WelcomeScene.pieces);
      await tester.flingFrom(below, const Offset(120, 0), 900);
      await story.wait(100);
      expect(story.now.scene, WelcomeScene.choose);
    }, variant: phone);

    testWidgets('a shake gathers the pieces, and a peak is a step', (
      tester,
    ) async {
      final story = await Story.open(tester);
      expect(story.senses.undoByShaking, isFalse);
      await story.scene(WelcomeScene.pieces);
      for (var i = 0; i < 3; i++) {
        story.senses.move(20);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 170)),
        );
        await tester.pump();
      }
      await story.wait(2500);
      expect(story.now.loose, isEmpty);

      await story.scene(WelcomeScene.friends);
      final before = story.now.race[WelcomeRacer.me];
      story.senses.move(20);
      await story.wait(50);
      expect(story.now.race[WelcomeRacer.me], isNot(before));
    }, variant: phone);

    testWidgets('the words of the shake are a button too', (tester) async {
      final story = await Story.open(tester);
      await story.scene(WelcomeScene.pieces);
      await tester.tap(find.text(ar.welcomeHintPhonePiecesShake));
      await story.wait(2500);
      expect(story.now.loose, isEmpty);
    }, variant: phone);

    testWidgets('holding the race keeps running', (tester) async {
      final story = await Story.open(tester);
      await story.scene(WelcomeScene.friends);
      final finger = await tester.startGesture(
        story.middleOf(WelcomePiece.training),
      );
      await story.wait(300);
      final first = story.parts.steps.value;
      await story.wait(800);
      expect(story.parts.steps.value, greaterThan(first));
      await finger.up();
      await story.wait(100);
      final last = story.parts.steps.value;
      await story.wait(500);
      expect(story.parts.steps.value, last);
    }, variant: phone);

    testWidgets('a finger may stay on the race while the scene goes', (
      tester,
    ) async {
      final story = await Story.open(tester);
      await story.scene(WelcomeScene.friends);
      final finger = await tester.startGesture(
        story.middleOf(WelcomePiece.training),
      );
      await story.wait(300);
      await story.scene(WelcomeScene.offline);
      await finger.up();
      await story.wait(300);
      expect(tester.takeException(), isNull);

      await story.scene(WelcomeScene.friends);
      final steps = story.parts.steps.value;
      await story.wait(600);
      expect(story.parts.steps.value, steps);
    }, variant: phone);

    testWidgets('a tap on the race is one step', (tester) async {
      final story = await Story.open(tester);
      await story.scene(WelcomeScene.friends);
      final before = story.parts.steps.value;
      await tester.tapAt(story.middleOf(WelcomePiece.training));
      await story.wait(100);
      expect(story.parts.steps.value, before + 1);
    }, variant: phone);

    testWidgets('back goes one scene back, and leaves from the first', (
      tester,
    ) async {
      final story = await Story.open(tester);
      await story.scene(WelcomeScene.pieces);
      expect(await tester.binding.handlePopRoute(), isTrue);
      await story.wait(100);
      expect(story.now.scene, WelcomeScene.plant);
      final left = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          left.add(call.method);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tester.binding.handlePopRoute();
      expect(left, contains('SystemNavigator.pop'));
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));

    testWidgets('it lets go of the sensors when it is left', (tester) async {
      final story = await Story.open(tester);
      expect(story.senses.feelsMovement, isTrue);
      await story.scene(WelcomeScene.end);
      await story.wait(3500);
      final start = find.widgetWithText(NamaaButton, ar.welcomeStart);
      await tester.tap(start);
      await story.wait(300);
      // The words and the buttons go, and only the plant stays.
      expect(start.hitTestable(), findsNothing);
      expect(
        tester
            .widgetList<FadeTransition>(
              find.ancestor(of: start, matching: find.byType(FadeTransition)),
            )
            .map((widget) => widget.opacity.value),
        contains(0),
      );
      expect(placeOf(story.router), NamaaRoutes.welcome);
      final plant = story.parts.stageBox!.localToGlobal(
        story.parts.world.plan.center,
      );
      await story.wait(500);
      expect(placeOf(story.router), NamaaRoutes.createAccount);
      final from = tester.widget<PottedPlant>(find.byType(PottedPlant)).from!;
      expect(from.box.center.dx, plant.dx);
      expect(from.ringSince, closeTo(240, 60));
      await story.wait(4000);
      expect(find.text(ar.accountCreateText), findsOneWidget);
      expect(story.senses.feelsMovement, isFalse);
      expect(story.senses.undoByShaking, isTrue);
    }, variant: phone);
  });

  group('on the computer', () {
    final computer = TargetPlatformVariant.only(TargetPlatform.windows);

    testWidgets('the keyboard plays the whole story', (tester) async {
      final story = await Story.open(tester, on: TargetPlatform.windows);
      Future<void> press(LogicalKeyboardKey key, [int ms = 100]) async {
        await tester.sendKeyEvent(key);
        await story.wait(ms);
      }

      await press(LogicalKeyboardKey.space);
      await press(LogicalKeyboardKey.space, 1500);
      expect(story.now.done, isTrue);
      await press(LogicalKeyboardKey.enter, 1500);
      expect(story.now.scene, WelcomeScene.pieces);
      await press(LogicalKeyboardKey.space, 2500);
      expect(story.now.loose, isEmpty);
      // Left goes on in Arabic.
      await press(LogicalKeyboardKey.arrowLeft, 1200);
      expect(story.now.scene, WelcomeScene.choose);
      await press(LogicalKeyboardKey.digit2);
      expect(story.now.chosen, {WelcomePiece.numbered[1]});
      await story.wait(2500);
      await press(LogicalKeyboardKey.arrowDown, 1200);
      expect(story.now.scene, WelcomeScene.friends);
      await press(LogicalKeyboardKey.digit1);
      expect(story.now.friends, [WelcomeRacer.friends.first]);
      for (var i = 0; i < 20; i++) {
        await press(LogicalKeyboardKey.space, 50);
      }
      await story.wait(1000);
      await press(LogicalKeyboardKey.enter, 1200);
      expect(story.now.scene, WelcomeScene.offline);
      await press(LogicalKeyboardKey.digit2);
      expect(story.now.waiting, 1);
      await press(LogicalKeyboardKey.space, 3000);
      expect(story.now.waiting, 0);
      await press(LogicalKeyboardKey.enter, 3500);
      expect(story.now.scene, WelcomeScene.end);
      expect(story.settings.state.welcomePassed, isFalse);
      await press(LogicalKeyboardKey.enter);
      expect(story.settings.state.welcomePassed, isTrue);
      await story.wait(2500);
      expect(placeOf(story.router), NamaaRoutes.createAccount);
    }, variant: computer);

    testWidgets('a piece is dragged to its place', (tester) async {
      final story = await Story.open(tester, on: TargetPlatform.windows);
      await story.scene(WelcomeScene.pieces);
      const piece = WelcomePiece.money;
      final from = story.middleOf(piece);
      final mouse = await tester.startGesture(
        from,
        kind: PointerDeviceKind.mouse,
      );
      await story.wait(50);
      expect(story.parts.world.held.value, piece);
      final way = story.placeOf(piece) - from;
      for (var i = 0; i < 10; i++) {
        await mouse.moveBy(way / 10);
        await story.wait(50);
      }
      expect(story.parts.world.near.value, isTrue);
      await mouse.up();
      await story.wait(100);
      expect(story.now.loose, isNot(contains(piece)));
      expect(story.parts.world.held.value, isNull);

      // Dropped far from its place, it stays loose.
      const other = WelcomePiece.dates;
      final again = await tester.startGesture(
        story.middleOf(other),
        kind: PointerDeviceKind.mouse,
      );
      await again.moveBy(const Offset(0, 30));
      await story.wait(50);
      await again.moveTo(
        story.parts.stageBox!.localToGlobal(const Offset(20, 700)),
      );
      await story.wait(50);
      await again.up();
      await story.wait(100);
      expect(story.now.loose, contains(other));
    }, variant: computer);

    for (final (size, high, wide) in const [
      (Size(1280, 800), 68.0, 300.0),
      (Size(880, 600), 60.0, 240.0),
    ]) {
      testWidgets('the start button stands still under the last words, at '
          '${size.width.toInt()}', (tester) async {
        final story = await Story.open(
          tester,
          on: TargetPlatform.windows,
          size: size,
        );
        while (story.now.scene != WelcomeScene.end) {
          story.cubit.open(WelcomeScene.end);
        }
        final start = find.widgetWithText(NamaaButton, ar.welcomeStart);
        await story.wait(1400);
        expect(start.hitTestable(), findsNothing);
        await story.wait(1000);
        final at = tester.getRect(start.hitTestable());
        expect(at.height, high);
        expect(at.width, greaterThanOrEqualTo(wide));
        final last = tester.getRect(
          find.textContaining(ar.welcomeEndText.split(' ').last).last,
        );
        expect(at.top - last.bottom, closeTo(40, 1));
        expect(at.right, closeTo(last.right, 1));

        // It keeps its place and its size, near the mouse and pressed.
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: at.bottomLeft + const Offset(-20, 20));
        await story.wait(400);
        expect(tester.getRect(start), at);
        await mouse.moveTo(at.center);
        await mouse.down(at.center);
        await story.wait(400);
        expect(tester.getRect(start), at);
        await mouse.up();
        await mouse.removePointer();
      }, variant: computer);
    }

    testWidgets('a notch of the wheel is one scene', (tester) async {
      final story = await Story.open(tester, on: TargetPlatform.windows);
      await story.scene(WelcomeScene.friends);
      final mouse = TestPointer(1, PointerDeviceKind.mouse)
        ..hover(const Offset(300, 300));
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, -100)));
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, -100)));
      await story.wait(100);
      expect(story.now.scene, WelcomeScene.choose);
    }, variant: computer);

    testWidgets('Tab reaches the buttons, which Enter presses', (tester) async {
      final story = await Story.open(tester, on: TargetPlatform.windows);
      await story.scene(WelcomeScene.friends);
      for (var i = 0; i < 30; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final focused = FocusManager.instance.primaryFocus?.context;
        if (focused == null) continue;
        if (find
            .descendant(
              of: find.byType(WelcomeLanguage),
              matching: find.byElementPredicate((e) => e == focused),
            )
            .evaluate()
            .isNotEmpty) {
          break;
        }
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await story.wait(100);
      expect(story.settings.state.language, 'en');
      expect(story.now.scene, WelcomeScene.friends);
    }, variant: computer);

    testWidgets('the language is beside the buttons of the window', (
      tester,
    ) async {
      await Story.open(tester, on: TargetPlatform.windows);
      final language = tester.getRect(find.byType(WelcomeLanguage));
      if (find.byType(NamaaWindowButtons).evaluate().isEmpty) return;
      final buttons = tester.getRect(find.byType(NamaaWindowButtons));
      expect(language.overlaps(buttons), isFalse);
      expect(language.center.dy, buttons.center.dy);
    }, variant: computer);
  });

  group('all that is drawn is touched where it is', () {
    for (final language in ['ar', 'en']) {
      Future<Story> open(WidgetTester tester, WelcomeScene scene) async {
        final story = await Story.open(
          tester,
          on: defaultTargetPlatform,
          language: language,
        );
        await story.scene(scene);
        return story;
      }

      testWidgets('each piece to choose, up to its corners, in $language', (
        tester,
      ) async {
        final story = await open(tester, WelcomeScene.choose);
        for (final piece in WelcomePiece.values) {
          final box = story.parts.world.pieces[piece]!.pose.rect.deflate(8);
          for (final at in [box.center, box.topLeft, box.bottomRight]) {
            final before = story.now.chosen.contains(piece);
            await tester.tapAt(story.parts.stageBox!.localToGlobal(at));
            await story.wait(50);
            expect(story.now.chosen.contains(piece), !before, reason: '$piece');
          }
        }
        expect(story.now.chosen, WelcomePiece.values.toSet());
      }, variant: const TargetPlatformVariant(systems));

      testWidgets('the friends, the race and the project in $language', (
        tester,
      ) async {
        final story = await open(tester, WelcomeScene.friends);
        for (final friend in WelcomeRacer.friends) {
          final before = story.now.friends.contains(friend);
          await tester.tap(find.byKey(story.parts.avatars[friend]!));
          await story.wait(50);
          expect(story.now.friends.contains(friend), !before);
        }
        final race = story.parts.world.pieces[WelcomePiece.training]!.pose.rect;
        for (final at in [race.centerLeft, race.centerRight]) {
          final before = story.parts.steps.value;
          await tester.tapAt(
            story.parts.stageBox!.localToGlobal(
              Offset.lerp(at, race.center, 0.1)!,
            ),
          );
          await story.wait(50);
          expect(story.parts.steps.value, before + 1);
        }
        final before = story.now.project;
        await tester.tapAt(story.middleOf(WelcomePiece.tasks));
        await story.wait(50);
        expect(story.now.project, isNot(before));
      }, variant: const TargetPlatformVariant(systems));

      testWidgets('the tasks and the sign of the internet in $language', (
        tester,
      ) async {
        final story = await open(tester, WelcomeScene.offline);
        for (var i = 0; i < 3; i++) {
          final before = story.now.here[i];
          await tester.tap(find.byKey(story.parts.here[i]));
          await story.wait(50);
          expect(story.now.here[i], !before, reason: 'task $i');
        }
        await tester.tap(find.byKey(story.parts.internet));
        await story.wait(50);
        expect(story.now.online, isTrue);
      }, variant: const TargetPlatformVariant(systems));
    }
  });

  testWidgets('the language changes where the story is', (tester) async {
    final story = await Story.open(tester, on: defaultTargetPlatform);
    await story.scene(WelcomeScene.choose);
    story.cubit.choose(WelcomePiece.reading);
    await story.wait(100);
    await tester.tap(find.byType(WelcomeLanguage));
    await story.wait(100);
    expect(story.now.scene, WelcomeScene.choose);
    expect(story.now.chosen, {WelcomePiece.reading});
    expect(story.settings.state.language, 'en');
    final title = en.welcomeChooseTitle;
    expect(
      story.cubit.mobile
          ? find.byWidgetPredicate(
              (widget) =>
                  widget is WelcomeTitle && widget.lines.join(' ') == title,
            )
          : find.text(title),
      findsOneWidget,
    );
  }, variant: const TargetPlatformVariant(systems));

  testWidgets('the sign follows the connection of the device', (tester) async {
    final story = await Story.open(tester, on: defaultTargetPlatform);
    await story.scene(WelcomeScene.offline);
    expect(story.now.online, isFalse);
    story.senses.connect(true);
    await story.wait(100);
    expect(story.now.online, isTrue);
    story.senses.connect(false);
    await story.wait(100);
    expect(story.now.online, isFalse);
  }, variant: const TargetPlatformVariant(systems));

  testWidgets('with less motion it is calm and feels no shaking', (
    tester,
  ) async {
    final story = await Story.open(
      tester,
      on: defaultTargetPlatform,
      still: true,
    );
    expect(story.senses.feelsMovement, isFalse);
    expect(story.now.done, isTrue);
    await tester.pumpAndSettle();
    await story.scene(WelcomeScene.end);
    await tester.tap(find.widgetWithText(NamaaButton, ar.welcomeStart));
    await story.wait(300);
    expect(placeOf(story.router), NamaaRoutes.createAccount);
  }, variant: const TargetPlatformVariant(systems));

  testWidgets('a screen reader gets the open scene only', (tester) async {
    final handle = tester.ensureSemantics();
    final story = await Story.open(tester, on: defaultTargetPlatform);
    await story.scene(WelcomeScene.choose);
    final words = <String>[];
    void read(SemanticsNode node) {
      words.add(node.label);
      node.visitChildren((child) {
        read(child);
        return true;
      });
    }

    read(
      tester
          .binding
          .renderViews
          .first
          .owner!
          .semanticsOwner!
          .rootSemanticsNode!,
    );
    final all = words.join('\n');
    expect(all, contains(ar.welcomeChooseText));
    expect(all, contains(ar.welcomePieceWorship));
    expect(all, isNot(contains(ar.welcomeOfflineText)));
    expect(all, isNot(contains(ar.welcomePlantText)));
    expect(all, isNot(contains(ar.welcomeFriendSara)));
    handle.dispose();
  }, variant: const TargetPlatformVariant(systems));
}
