import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/core/onboarding/logic/name_rule.dart';
import 'package:namaa/core/onboarding/logic/onboarding_cubit.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft.dart';
import 'package:namaa/foundation/account/about_user.dart';

void main() {
  final kept = <OnboardingDraft>[];
  setUp(kept.clear);

  Future<OnboardingCubit> open([
    OnboardingDraft draft = const OnboardingDraft(),
  ]) async {
    final cubit = OnboardingCubit(
      report: (_, _) {},
      finish: (_) async {},
      clock: () => DateTime(2027),
      load: () async => draft,
      keep: (draft) async => kept.add(draft),
    );
    await pumpEventQueue();
    return cubit;
  }

  test('begins with the draft that it is given', () async {
    final cubit = await open(
      firstDraft(saved: const AboutUser(), googleName: 'sara hassan'),
    );
    expect(cubit.state.draft!.firstName, 'Sara');
    expect(cubit.state.draft!.familyName, 'Hassan');
    expect(kept, isEmpty);
    await cubit.close();
  });

  test('writes down every change, the last one also on closing', () async {
    final slow = Completer<void>();
    var first = true;
    final cubit = OnboardingCubit(
      report: (_, _) {},
      finish: (_) async {},
      clock: () => DateTime(2027),
      load: () async => const OnboardingDraft(),
      keep: (draft) async {
        if (first) {
          first = false;
          await slow.future;
        }
        kept.add(draft);
      },
    );
    await pumpEventQueue();
    expect(cubit.write(NameField.first, 'o'), 'O');
    expect(cubit.write(NameField.first, 'Om'), 'Om');
    var closed = false;
    unawaited(cubit.close().then((_) => closed = true));
    await pumpEventQueue();
    expect(closed, isFalse);
    slow.complete();
    await pumpEventQueue();
    expect(closed, isTrue);
    expect([for (final draft in kept) draft.firstName], ['O', 'Om']);
  });

  test('tells what was refused, and plays the same again', () async {
    final cubit = await open();
    expect(cubit.write(NameField.first, 'سارة7'), 'سارة');
    var notice = cubit.state.notices[NameField.first]!;
    expect(notice.reason, NameRefusal.notALetter);
    expect((notice.refused, notice.plays), ('7', 1));
    expect(cubit.write(NameField.first, 'سارة5'), 'سارة');
    notice = cubit.state.notices[NameField.first]!;
    expect((notice.refused, notice.plays), ('5', 2));
    // The next letter takes it away.
    cubit.write(NameField.first, 'سارةا');
    expect(cubit.state.notices, isEmpty);
    cubit.write(NameField.first, 'ا' * 21);
    expect(cubit.state.notices[NameField.first]!.reason, NameRefusal.tooLong);
    expect(cubit.state.draft!.firstName.length, 20);
    cubit.leave(NameField.first);
    expect(cubit.state.notices, isEmpty);
    await cubit.close();
  });

  testWidgets('a notice goes by itself', (tester) async {
    final cubit = OnboardingCubit(
      report: (_, _) {},
      finish: (_) async {},
      clock: () => DateTime(2027),
      load: () async => const OnboardingDraft(),
      keep: (_) async {},
    );
    await tester.pump();
    cubit.write(NameField.first, '7');
    await tester.pump(const Duration(seconds: 4));
    expect(cubit.state.notices, isNotEmpty);
    await tester.pump(const Duration(seconds: 1));
    expect(cubit.state.notices, isEmpty);
    unawaited(cubit.close());
    await tester.pump();
  });

  test('leaving a field takes the separator at its end', () async {
    final cubit = await open();
    expect(cubit.write(NameField.family, 'عبد '), 'عبد ');
    expect(cubit.leave(NameField.family), 'عبد');
    await pumpEventQueue();
    expect(kept.last.familyName, 'عبد');
    await cubit.close();
  });

  test('the button says what is missing, and then goes on', () async {
    final cubit = await open();
    expect(cubit.next(), NameField.first);
    expect(cubit.state.missing, {NameField.first, NameField.family});
    expect(cubit.state.misses, 1);
    expect(cubit.next(), NameField.first);
    expect(cubit.state.misses, 2);

    cubit.write(NameField.first, 'Sara');
    expect(cubit.state.missing, {NameField.family});
    expect(cubit.next(), NameField.family);
    cubit.write(NameField.family, 'Ali ');
    expect(cubit.next(), isNull);
    expect(cubit.state.draft!.step, OnboardingStep.gender);
    expect(cubit.state.draft!.familyName, 'Ali');
    await pumpEventQueue();
    expect(kept.last.step, OnboardingStep.gender);

    cubit.back();
    expect(cubit.state.draft!.step, OnboardingStep.names);
    expect(cubit.state.draft!.firstName, 'Sara');
    cubit.back();
    expect(cubit.state.draft!.step, OnboardingStep.names);
    await cubit.close();
  });

  test('a write that fails does not stop the next one', () async {
    var tries = 0;
    final cubit = OnboardingCubit(
      report: (_, _) {},
      finish: (_) async {},
      clock: () => DateTime(2027),
      load: () async => const OnboardingDraft(),
      keep: (draft) async {
        if (++tries == 1) throw StateError('full');
        kept.add(draft);
      },
    );
    await pumpEventQueue();
    await runZonedGuarded(() async {
      cubit
        ..write(NameField.first, 'A')
        ..write(NameField.first, 'Ab');
      await pumpEventQueue();
    }, (_, _) {});
    expect(kept.single.firstName, 'Ab');
    await cubit.close();
  });

  test('a write that fails is reported', () async {
    final heard = <Object>[];
    final cubit = OnboardingCubit(
      report: (error, _) => heard.add(error),
      finish: (_) async {},
      clock: () => DateTime(2027),
      load: () async => const OnboardingDraft(),
      keep: (_) async => throw StateError('full'),
    );
    await pumpEventQueue();
    cubit.write(NameField.first, 'A');
    await pumpEventQueue();
    expect(heard.single, isA<StateError>());
    await cubit.close();
  });

  const atChoice = OnboardingDraft(
    step: OnboardingStep.gender,
    firstName: 'Sara',
    familyName: 'Hassan',
  );

  /// On the fake clock of a test.
  Future<OnboardingCubit> openInTest(WidgetTester tester) async {
    final cubit = OnboardingCubit(
      report: (_, _) {},
      finish: (_) async {},
      clock: () => DateTime(2027),
      load: () async => atChoice,
      keep: (draft) async => kept.add(draft),
    );
    await tester.pump();
    return cubit;
  }

  testWidgets('a choice is kept at once and goes on by itself', (tester) async {
    final cubit = await openInTest(tester);
    cubit.choose(Gender.female);
    expect(cubit.state.choosing, isTrue);
    expect(cubit.state.draft!.step, OnboardingStep.gender);
    expect(cubit.state.draft!.gender, Gender.female);
    // Nothing else is taken meanwhile.
    cubit
      ..choose(Gender.male)
      ..back();
    expect(cubit.state.draft!.gender, Gender.female);
    expect(cubit.state.draft!.step, OnboardingStep.gender);
    await tester.pump(const Duration(milliseconds: 879));
    expect(cubit.state.draft!.step, OnboardingStep.gender);
    await tester.pump(const Duration(milliseconds: 1));
    expect(cubit.state.draft!.step, OnboardingStep.birthDate);
    expect(cubit.state.choosing, isFalse);

    cubit.back();
    expect(cubit.state.draft!.step, OnboardingStep.gender);
    expect(cubit.state.draft!.gender, Gender.female);
    cubit.back();
    expect(cubit.state.draft!.step, OnboardingStep.names);
  });

  test('with motion reduced the next step is there at once', () async {
    final cubit = await open(atChoice);
    cubit.choose(Gender.male, still: true);
    expect(cubit.state.draft!.step, OnboardingStep.birthDate);
    expect(cubit.state.choosing, isFalse);
    await pumpEventQueue();
    expect(kept.single.gender, Gender.male);
    await cubit.close();
  });

  testWidgets('closing while a word is on the screen keeps the choice', (
    tester,
  ) async {
    final cubit = await openInTest(tester);
    cubit.choose(Gender.female);
    unawaited(cubit.close());
    await tester.pump(const Duration(seconds: 2));
    expect(kept.last.gender, Gender.female);
    expect(kept.last.step, OnboardingStep.gender);
  });
}
