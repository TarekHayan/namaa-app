import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft.dart';
import 'package:namaa/core/onboarding/stretch_word.dart';
import 'package:namaa/foundation/account/about_user.dart';

import '../../support/namaa_host.dart' show recordHaptics;
import '../../support/real_fonts.dart';
import 'onboarding_host.dart';

const _words = {
  'ar': (
    question: 'نكلّمك إزاي؟',
    male: 'ذكر',
    female: 'أنثى',
    birth: 'عيد ميلادك إمتى؟',
    first: 'سارة',
    family: 'محمود',
    button: 'نكمّل',
    masculine: 'كمّل',
    feminine: 'كمّلي',
  ),
  'en': (
    question: 'How should we talk to you?',
    male: 'Male',
    female: 'Female',
    birth: 'When is your birthday?',
    first: 'Sara',
    family: 'Hassan',
    button: 'Let’s keep going',
    masculine: 'Let’s keep going',
    feminine: 'Let’s keep going',
  ),
};

const _atChoice = OnboardingDraft(
  step: OnboardingStep.gender,
  firstName: 'سارة',
  familyName: 'محمود',
);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadRealFonts();
  });

  Finder half(Gender gender) => find.byKey(Key('gender_${gender.name}'));
  Finder button() => find.byKey(const Key('main_button'));
  Finder back() => find.byKey(const Key('back_button'));

  // The two names come first among the stretching words.
  StretchController male(OnboardingHost host) => host.word(2);
  StretchController female(OnboardingHost host) => host.word(3);

  double shown(WidgetTester tester, Gender gender) => tester
      .widget<AnimatedOpacity>(
        find.descendant(
          of: find.byKey(ValueKey('word_${gender.name}')),
          matching: find.byType(AnimatedOpacity),
        ),
      )
      .opacity;

  StretchInk ink(WidgetTester tester, Gender gender) => tester
      .widget<StretchWord>(
        find.descendant(
          of: find.byKey(ValueKey('word_${gender.name}')),
          matching: find.byType(StretchWord),
        ),
      )
      .ink;

  Future<OnboardingStep> step(OnboardingHost host) async =>
      (await host.kept())!.step;

  for (final platform in [mobile, desktop]) {
    for (final language in ['ar', 'en']) {
      final words = _words[language]!;
      group('${platform.name} $language', () {
        testWidgets('a press chooses, and the birth date comes', (
          tester,
        ) async {
          final haptics = recordHaptics(tester);
          final host = await pumpOnboarding(
            tester,
            platform: platform,
            language: language,
          );
          await host.write('first', words.first);
          await host.write('family', words.family);
          await tester.tap(button());
          await tester.pump();
          // The words are not there before their turn.
          expect(shown(tester, Gender.male), 0);
          await tester.pump(const Duration(milliseconds: 310));
          expect(shown(tester, Gender.male), 1);
          expect(shown(tester, Gender.female), 0);
          await host.rest();
          expect(find.text(words.question), findsOneWidget);
          expect(male(host).text, words.male);
          expect(female(host).text, words.female);
          final written = female(host).size;
          final first = host.word(0).middle;

          // The opening had its own.
          haptics.clear();

          // Anywhere in the half.
          final area = tester.getRect(half(Gender.female));
          await tester.tapAt(area.topLeft + const Offset(12, 12));
          await tester.pump();
          await tester.tap(half(Gender.male), warnIfMissed: false);
          await tester.pump(const Duration(milliseconds: 500));
          expect(haptics.length, platform == mobile ? 1 : 0);
          expect(female(host).size, greaterThan(written));
          expect(
            female(host).middle.dx,
            closeTo(tester.view.physicalSize.width / 2, 2),
          );
          expect(shown(tester, Gender.male), 0);
          expect(shown(tester, Gender.female), 1);
          await tester.pump(const Duration(milliseconds: 240));
          expect(shown(tester, Gender.female), 0);
          await host.rest();
          expect(find.text(words.birth), findsOneWidget);
          // The name stays where it is.
          expect(host.word(0).middle, first);
          final kept = await host.kept();
          expect(kept!.gender, Gender.female);
          expect(kept.step, OnboardingStep.birthDate);
          await host.close();
        });

        testWidgets('a choice come back to is marked, and may change', (
          tester,
        ) async {
          final host = await pumpOnboarding(
            tester,
            platform: platform,
            language: language,
          );
          await host.write('first', words.first);
          await host.write('family', words.family);
          await tester.tap(button());
          await host.rest();
          final plain = female(host).width;
          await tester.tap(half(Gender.female));
          await host.rest();
          await tester.tap(back());
          await tester.pump();
          expect(shown(tester, Gender.female), 0);
          await tester.pump(const Duration(milliseconds: 70));
          expect(shown(tester, Gender.female), 1);
          expect(shown(tester, Gender.male), 1);
          await host.rest();
          expect(ink(tester, Gender.female), StretchInk.written);
          expect(ink(tester, Gender.male), StretchInk.unchosen);
          // Arabic stretches, English grows.
          expect(
            female(host).width,
            closeTo(plain * (language == 'ar' ? 1.55 : 1.08), 1),
          );

          await tester.tap(back());
          await host.rest();
          // The hidden step of the date has the same words.
          expect(
            find.descendant(of: button(), matching: find.text(words.feminine)),
            findsOneWidget,
          );
          await tester.tap(button());
          await host.rest();
          await tester.tap(half(Gender.male));
          await host.rest();
          expect((await host.kept())!.gender, Gender.male);
          await tester.tap(back());
          await host.rest();
          await tester.tap(back());
          await host.rest();
          // The hidden step of the date has the same words.
          expect(
            find.descendant(of: button(), matching: find.text(words.masculine)),
            findsOneWidget,
          );
          await host.close();
        });
      });
    }
  }

  testWidgets('the words change while the chosen one is on the screen', (
    tester,
  ) async {
    final host = await pumpOnboarding(tester, draft: _atChoice);
    expect(find.text('نكمّل'), findsOneWidget);
    await tester.tap(half(Gender.female));
    await tester.pump();
    await tester.pump();
    // The step of the names is still in the tree, unseen.
    expect(find.text('كمّلي'), findsOneWidget);
    await host.rest();
    await host.close();
  });

  testWidgets('a kept choice speaks from the first words', (tester) async {
    final host = await pumpOnboarding(
      tester,
      draft: const OnboardingDraft(gender: Gender.female),
      rest: false,
    );
    for (var i = 0; i < 100 && button().evaluate().isEmpty; i++) {
      await tester.pump();
    }
    expect(find.text('كمّلي'), findsOneWidget);
    expect(find.text('نكمّل'), findsNothing);
    await host.rest();
    await host.close();
  });

  testWidgets('a page opened on the choice has it marked', (tester) async {
    final host = await pumpOnboarding(
      tester,
      draft: const OnboardingDraft(
        step: OnboardingStep.gender,
        firstName: 'عمر',
        familyName: 'حسن',
        gender: Gender.male,
      ),
    );
    expect(shown(tester, Gender.male), 1);
    expect(ink(tester, Gender.female), StretchInk.unchosen);
    expect(find.text('كمّل'), findsOneWidget);
    await host.close();
  });

  testWidgets('the pointer over a word stretches it', (tester) async {
    final host = await pumpOnboarding(
      tester,
      platform: desktop,
      draft: _atChoice,
    );
    final plain = male(host).width;
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(half(Gender.male)));
    await host.rest();
    expect(male(host).width, closeTo(plain * 1.55, 1));
    expect(female(host).width, lessThan(plain * 1.55));
    await mouse.moveTo(Offset.zero);
    await host.rest();
    expect(male(host).width, closeTo(plain, 1));
    await mouse.removePointer();
    await host.close();
  });

  testWidgets('the arrows stand on a word, Enter and Space choose it', (
    tester,
  ) async {
    bool ring(Gender gender) =>
        tester
            .widget<CustomPaint>(
              find.descendant(
                of: half(gender),
                matching: find.byKey(const Key('focus_ring')),
              ),
            )
            .foregroundPainter !=
        null;

    for (final (language, key, wanted, choose) in [
      // The man is on the right in Arabic, and on the left in English.
      (
        'ar',
        LogicalKeyboardKey.arrowRight,
        Gender.male,
        LogicalKeyboardKey.enter,
      ),
      (
        'ar',
        LogicalKeyboardKey.arrowLeft,
        Gender.female,
        LogicalKeyboardKey.space,
      ),
      (
        'en',
        LogicalKeyboardKey.arrowRight,
        Gender.female,
        LogicalKeyboardKey.enter,
      ),
    ]) {
      final host = await pumpOnboarding(
        tester,
        platform: desktop,
        language: language,
        draft: _atChoice,
      );
      // Nothing is marked before an arrow, and Enter chooses nothing.
      expect([ring(Gender.male), ring(Gender.female)], [false, false]);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await host.rest();
      expect(await step(host), OnboardingStep.gender);
      final plain = male(host).width;
      final word = wanted == Gender.male ? male : female;
      final before = word(host).width;

      await tester.sendKeyEvent(key);
      await host.rest();
      expect(ring(wanted), isTrue, reason: '$language ${wanted.name}');
      expect(word(host).width, greaterThan(before), reason: '$plain');
      await tester.sendKeyEvent(choose);
      await tester.pump(const Duration(milliseconds: 50));
      expect(ring(wanted), isFalse, reason: 'the word takes the screen');
      await host.rest();
      expect((await host.kept())!.gender, wanted);
      expect(await step(host), OnboardingStep.birthDate);
      await host.close();
    }
  });

  testWidgets('Esc, the arrow and Android go a step back', (tester) async {
    final host = await pumpOnboarding(
      tester,
      platform: desktop,
      draft: const OnboardingDraft(
        step: OnboardingStep.birthDate,
        firstName: 'سارة',
        familyName: 'محمود',
        gender: Gender.female,
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await host.rest();
    expect(await step(host), OnboardingStep.gender);
    await tester.tap(half(Gender.female));
    await tester.pump();
    // Not while the word is on its way.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.binding.handlePopRoute();
    await host.rest();
    expect(await step(host), OnboardingStep.birthDate);
    await tester.binding.handlePopRoute();
    await host.rest();
    expect(await step(host), OnboardingStep.gender);
    await tester.tap(back());
    await host.rest();
    expect(await step(host), OnboardingStep.names);
    await host.close();
  });

  testWidgets('leaving while a word is on the screen breaks nothing', (
    tester,
  ) async {
    final host = await pumpOnboarding(tester, draft: _atChoice);
    await tester.tap(half(Gender.female));
    await tester.pump(const Duration(milliseconds: 100));
    await host.close();
    expect(tester.takeException(), isNull);
  });

  testWidgets('with motion reduced the birth date is there at once', (
    tester,
  ) async {
    final host = await pumpOnboarding(tester, draft: _atChoice, still: true);
    expect(shown(tester, Gender.male), 1);
    expect(shown(tester, Gender.female), 1);
    await tester.tap(half(Gender.male));
    await tester.pump();
    await tester.pump();
    expect(find.text('عيد ميلادك إمتى؟'), findsOneWidget);
    expect(shown(tester, Gender.male), 0);
    await host.close();
  });

  testWidgets('a screen reader hears two buttons and which is chosen', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final host = await pumpOnboarding(
      tester,
      draft: const OnboardingDraft(
        step: OnboardingStep.gender,
        firstName: 'سارة',
        familyName: 'محمود',
        gender: Gender.female,
      ),
    );
    for (final (label, chosen) in [('ذكر', false), ('أنثى', true)]) {
      expect(find.semantics.byLabel(label), findsOne);
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        isSemantics(label: label, isButton: true, isSelected: chosen),
      );
    }
    await host.close();
    semantics.dispose();
  });

  testWidgets('large text fits on the step of the choice', (tester) async {
    for (final (platform, size) in [
      (mobile, const Size(360, 640)),
      (desktop, const Size(880, 600)),
    ]) {
      final host = await pumpOnboarding(
        tester,
        platform: platform,
        size: size,
        textScale: 2,
        draft: _atChoice,
      );
      expect(tester.takeException(), isNull);
      final question = tester.getRect(find.text('نكلّمك إزاي؟'));
      expect(
        tester.getRect(half(Gender.male)).top,
        greaterThanOrEqualTo(question.bottom),
      );
      await host.close();
    }
  });
}
