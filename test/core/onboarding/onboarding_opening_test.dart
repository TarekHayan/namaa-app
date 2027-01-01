import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft.dart';
import 'package:namaa/core/onboarding/stretch_word.dart';
import 'package:namaa/foundation/account/account_state.dart';

import '../../support/namaa_host.dart';
import '../../support/real_fonts.dart';
import 'onboarding_host.dart';

Finder _opening() => find.byKey(const Key('opening'));

Finder _in(Type type) =>
    find.descendant(of: _opening(), matching: find.byType(type));

List<double> _shown(WidgetTester tester) => [
  for (final each in tester.widgetList<AnimatedOpacity>(_in(AnimatedOpacity)))
    each.opacity,
];

List<StretchController> _words(WidgetTester tester) => [
  for (final each in tester.widgetList<StretchWord>(_in(StretchWord)))
    each.controller,
];

Finder _names() => find.byKey(const Key('field_first'));

Future<void> _pass(WidgetTester tester, int milliseconds) =>
    tester.pump(Duration(milliseconds: milliseconds));

/// The page at the moment its opening comes.
Future<OnboardingHost> _open(
  WidgetTester tester, {
  TargetPlatform platform = mobile,
  String language = 'ar',
  bool still = false,
  OnboardingDraft? draft,
  VoidCallback? onDone,
}) async {
  final host = await pumpOnboarding(
    tester,
    platform: platform,
    language: language,
    still: still,
    draft: draft,
    onDone: onDone,
    opening: true,
    rest: false,
  );
  for (var i = 0; i < 5 && _opening().evaluate().isEmpty; i++) {
    await tester.pump();
  }
  return host;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadRealFonts();
  });

  for (final platform in [mobile, desktop]) {
    for (final language in ['ar', 'en']) {
      testWidgets('the words come one by one, the middle one opens, and they '
          'leave, $platform $language', (tester) async {
        final haptics = recordHaptics(tester);
        final host = await _open(
          tester,
          platform: platform,
          language: language,
        );
        expect(_shown(tester), [0, 0, 0]);
        await _pass(tester, 250);
        expect(haptics, platform == mobile ? ['lightImpact'] : isEmpty);
        await _pass(tester, 60);
        expect(_shown(tester), [1, 0, 0]);
        await _pass(tester, 170);
        expect(_shown(tester), [1, 1, 0]);
        await _pass(tester, 170);
        expect(_shown(tester), [1, 1, 1]);

        await _pass(tester, 340);
        final growing = _words(tester)[language == 'ar' ? 1 : 2];
        final before = growing.width;
        await _pass(tester, 20);
        expect(haptics.length, platform == mobile ? 2 : 0);
        for (var i = 0; i < 20; i++) {
          await _pass(tester, 50);
        }
        expect(growing.width, greaterThan(before * 1.2));

        // 2010 by now.
        await _pass(tester, 360);
        expect(_names(), findsNothing);
        await _pass(tester, 40);
        expect(_names(), findsOneWidget);
        expect(_opening(), findsOneWidget);
        await _pass(tester, 340);
        await tester.pump();
        expect(_opening(), findsNothing);
        await host.rest();
        await host.close();
      });
    }

    for (final way in ['touch', 'Enter', 'Space']) {
      testWidgets('a $way passes it, and it does not come again, $platform', (
        tester,
      ) async {
        final host = await _open(tester, platform: platform);
        expect(await host.kept(), isNull);
        await _pass(tester, 500);
        if (way == 'touch') {
          await tester.tapAt(const Offset(40, 300));
        } else {
          await tester.sendKeyEvent(
            way == 'Enter'
                ? LogicalKeyboardKey.enter
                : LogicalKeyboardKey.space,
          );
        }
        await tester.pump();
        expect(_names(), findsOneWidget);
        // Kept at once, though nothing was written.
        await _pass(tester, 340);
        await tester.pump();
        expect(_opening(), findsNothing);
        expect((await host.kept())!.step, OnboardingStep.names);
        await host.rest();
        await host.close();
      });
    }

    testWidgets('a kept draft opens on its step, without it, $platform', (
      tester,
    ) async {
      final host = await pumpOnboarding(
        tester,
        platform: platform,
        opening: true,
        draft: const OnboardingDraft(
          step: OnboardingStep.gender,
          firstName: 'سارة',
          familyName: 'محمود',
        ),
      );
      expect(_opening(), findsNothing);
      expect(find.byKey(const Key('gender_male')), findsOneWidget);
      await host.close();
    });
  }

  for (final written in [false, true]) {
    testWidgets('it does not come again after the app was closed, '
        '${written ? 'with' : 'without'} anything written', (tester) async {
      final host = await _open(tester);
      await _pass(tester, 500);
      await tester.tapAt(const Offset(40, 300));
      await host.rest();
      if (written) await host.write('first', 'منى');
      await host.reopen();
      expect(_opening(), findsNothing);
      expect(_names(), findsOneWidget);
      if (written) expect(host.text('first').text, 'منى');
      await host.close();
    });
  }

  testWidgets('the computer focuses the name once it has passed', (
    tester,
  ) async {
    final host = await _open(tester, platform: desktop);
    await _pass(tester, 1500);
    expect(_names(), findsNothing);
    await tester.tapAt(const Offset(40, 300));
    await tester.pump();
    await _pass(tester, 700);
    expect(host.focused('first'), false);
    await _pass(tester, 70);
    expect(host.focused('first'), true);
    await host.close();
  });

  testWidgets('the language button does not pass it, and the words are in '
      'place at once', (tester) async {
    final host = await _open(tester);
    await _pass(tester, 1900);
    await tester.tap(find.byKey(const Key('language_button')));
    await tester.pump();
    await tester.pump();
    expect(_names(), findsNothing);
    final words = _words(tester);
    expect(words[2].text, 'you');
    final size = words[2].size, middle = words[2].middle;
    await _pass(tester, 100);
    expect(words[2].size, size);
    expect(words[2].middle, middle);
    await _pass(tester, 500);
    await host.rest();
    await host.close();
  });

  testWidgets('with Reduce Motion it stands open, then the names', (
    tester,
  ) async {
    final haptics = recordHaptics(tester);
    final host = await _open(tester, still: true);
    await tester.pump();
    expect(_shown(tester), [1, 1, 1]);
    final width = _words(tester)[1].width;
    expect(width, closeTo(390 - 56, 1));
    await _pass(tester, 1450);
    expect(_names(), findsNothing);
    await _pass(tester, 100);
    await tester.pump();
    expect(_names(), findsOneWidget);
    expect(_opening(), findsNothing);
    expect(haptics, ['lightImpact', 'selectionClick']);
    await host.close();
  });

  testWidgets(
    'it is read as one sentence, and a screen reader is let read it',
    (tester) async {
      final semantics = tester.ensureSemantics();
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final host = await _open(tester);
      const sentence = 'خلّينا نعرفك أكتر';
      expect(
        tester.getSemantics(find.bySemanticsLabel(sentence)),
        isSemantics(label: sentence, isLiveRegion: true, hasTapAction: true),
      );
      // 1200 and 100 for each of its letters, after the 240.
      await _pass(tester, 240 + 1200 + 100 * sentence.length - 50);
      expect(_names(), findsNothing);
      await _pass(tester, 100);
      expect(_names(), findsOneWidget);
      await host.rest();
      semantics.dispose();
      await host.close();
    },
  );

  testWidgets('answers from elsewhere end it at once', (tester) async {
    var done = 0;
    final host = await _open(tester, onDone: () => done++);
    await _pass(tester, 800);
    await host.opens();
    await tester.pump();
    expect(done, 1);
    await host.rest();
    expect(done, 1);
    expect(find.byKey(const Key('greeting')), findsNothing);
    expect(await host.kept(), isNull);
    expect(host.who.state, isA<SignedIn>());
    await host.close();
  });
}
