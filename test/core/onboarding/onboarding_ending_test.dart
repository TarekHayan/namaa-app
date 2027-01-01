import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft.dart';
import 'package:namaa/foundation/account/about_user.dart';

import '../../support/namaa_host.dart';
import '../../support/real_fonts.dart';
import 'onboarding_host.dart';

const _filled = OnboardingDraft(
  step: OnboardingStep.birthDate,
  firstName: 'سارة',
  familyName: 'محمود',
  gender: Gender.female,
  day: '23',
  month: '12',
  year: '1998',
);

Finder _greeting() => find.byKey(const Key('greeting'));

Future<void> _pass(WidgetTester tester, int milliseconds) =>
    tester.pump(Duration(milliseconds: milliseconds));

/// Saves the date and stops at the moment the ending begins.
Future<OnboardingHost> _end(
  WidgetTester tester, {
  TargetPlatform platform = mobile,
  bool still = false,
  double textScale = 1,
  VoidCallback? onDone,
}) async {
  final host = await pumpOnboarding(
    tester,
    platform: platform,
    still: still,
    textScale: textScale,
    draft: _filled,
    onDone: onDone,
  );
  final button = find.byKey(const Key('finish_button'));
  await tester.ensureVisible(button);
  await tester.pump();
  await tester.tap(button);
  await tester.pump();
  // The account says so once the answers are saved.
  await _pass(tester, 100);
  await host.opens();
  expect(_greeting(), findsNothing);
  await _pass(tester, 440);
  await tester.pump();
  return host;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadRealFonts();
  });

  for (final platform in [mobile, desktop]) {
    testWidgets('the name fills the screen, is greeted, and the app comes '
        'once, $platform', (tester) async {
      final haptics = recordHaptics(tester);
      var done = 0;
      var closed = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemNavigator.pop') closed++;
          if (call.method == 'HapticFeedback.vibrate') {
            haptics.add('${call.arguments}'.split('.').last);
          }
          return null;
        },
      );
      final host = await _end(tester, platform: platform, onDone: () => done++);
      final name = host.word(0);
      final small = name.size;
      expect(haptics, platform == mobile ? ['successNotification'] : isEmpty);
      expect(_greeting(), findsOneWidget);
      expect(
        tester
            .widget<IgnorePointer>(
              find
                  .ancestor(
                    of: find.byKey(const Key('back_button')),
                    matching: find.byType(IgnorePointer),
                  )
                  .first,
            )
            .ignoring,
        true,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.binding.handlePopRoute();
      expect(closed, 0);
      await _pass(tester, 1000);
      expect(find.text('اتشرفنا يا'), findsOneWidget);
      // The same word, grown.
      expect(host.word(0), same(name));
      expect(name.size, greaterThan(small * 3));
      expect(name.width, closeTo(platform == mobile ? 342 : 1168, 1));
      await _pass(tester, 1400);
      expect(done, 0);
      await _pass(tester, 150);
      expect(done, 1);
      await host.opens();
      await host.rest();
      expect(done, 1);
      expect(haptics.length, platform == mobile ? 1 : 0);
      await host.close();
    });
  }

  testWidgets('with Reduce Motion it stands 1500', (tester) async {
    var done = 0;
    final host = await _end(tester, still: true, onDone: () => done++);
    expect(host.word(0).size, closeTo(140, 1));
    expect(_greeting(), findsOneWidget);
    await _pass(tester, 1400);
    expect(done, 0);
    await _pass(tester, 150);
    expect(done, 1);
    await host.close();
  });

  testWidgets('it is read with the name, and a screen reader is let read it', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    var done = 0;
    final host = await _end(tester, onDone: () => done++);
    const sentence = 'اتشرفنا يا سارة';
    expect(
      tester.getSemantics(find.bySemanticsLabel(sentence)),
      isSemantics(label: sentence, isLiveRegion: true),
    );
    // The greeting comes after 460, then 1200 and 100 for each letter.
    await _pass(tester, 460 + 1200 + 100 * sentence.length - 100);
    expect(done, 0);
    await _pass(tester, 150);
    expect(done, 1);
    semantics.dispose();
    await host.close();
  });

  testWidgets('large text grows the greeting and not the name', (tester) async {
    final host = await _end(tester, textScale: 2);
    await _pass(tester, 1500);
    expect(tester.getSize(_greeting()).height, greaterThan(60));
    expect(tester.getBottomLeft(_greeting()).dy, closeTo(277 + 42, 1));
    expect(host.word(0).size, closeTo(140, 1));
    await _pass(tester, 1200);
    await host.close();
  });

  testWidgets('another language in the middle is in place at once', (
    tester,
  ) async {
    final host = await _end(tester);
    await _pass(tester, 900);
    await tester.tap(find.byKey(const Key('language_button')));
    await tester.pump();
    await tester.pump();
    final name = host.word(0);
    final size = name.size, middle = name.middle;
    expect(find.text('Nice to meet you,'), findsOneWidget);
    await _pass(tester, 100);
    expect(name.size, size);
    expect(name.middle, middle);
    await _pass(tester, 1600);
    await host.close();
  });
}
