import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/core/onboarding/logic/birth_date_rule.dart';
import 'package:namaa/core/onboarding/logic/onboarding_cubit.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft.dart';
import 'package:namaa/foundation/account/about_user.dart';

const _atDate = OnboardingDraft(
  step: OnboardingStep.birthDate,
  firstName: 'سارة',
  familyName: 'محمود',
  gender: Gender.female,
);

class _Errors extends BlocObserver {
  final errors = <Object>[];

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    errors.add(error);
    super.onError(bloc, error, stackTrace);
  }
}

void main() {
  final kept = <OnboardingDraft>[];
  final saved = <AboutUser>[];
  setUp(() {
    kept.clear();
    saved.clear();
  });

  Future<OnboardingCubit> open(
    WidgetTester tester, {
    OnboardingDraft draft = _atDate,
    Future<void> Function(AboutUser about)? finish,
    Future<void> Function(OnboardingDraft draft)? keep,
  }) async {
    final cubit = OnboardingCubit(
      report: (_, _) {},
      load: () async => draft,
      keep: keep ?? (draft) async => kept.add(draft),
      finish: finish ?? (about) async => saved.add(about),
      clock: () => DateTime(2027, 1, 1),
    );
    await tester.pump();
    return cubit;
  }

  OnboardingDraft date(String day, String month, String year) =>
      _atDate.copyWith(day: day, month: month, year: year);

  testWidgets('a box that is full or a separator moves on', (tester) async {
    final cubit = await open(tester);
    expect(cubit.writeDate(DateBox.day, '2'), null);
    expect(cubit.writeDate(DateBox.day, '23'), DateBox.month);
    expect(cubit.writeDate(DateBox.month, '1'), null);
    expect(cubit.writeDate(DateBox.month, '1/'), DateBox.year);
    expect(cubit.writeDate(DateBox.year, '١٩٩٨'), null);
    expect(cubit.state.draft!.day, '23');
    expect(cubit.state.draft!.month, '1');
    expect(cubit.state.draft!.year, '1998');
    await tester.pump();
    expect(kept.last, cubit.state.draft);
  });

  testWidgets('a pasted date fills the three', (tester) async {
    final cubit = await open(tester);
    expect(cubit.writeDate(DateBox.day, '23/12/1998'), DateBox.year);
    expect(cubit.state.draft, date('23', '12', '1998'));
  });

  testWidgets('a whole date pasted after what a box holds', (tester) async {
    final cubit = await open(tester);
    cubit.writeDate(DateBox.day, '1');
    expect(cubit.writeDate(DateBox.day, '15/12/1998'), DateBox.year);
    expect(cubit.state.draft!.date, (day: '5', month: '12', year: '1998'));
    expect(cubit.writeDate(DateBox.year, '199823/١٢/1997'), DateBox.year);
    expect(cubit.state.draft!.date, (day: '23', month: '12', year: '1997'));
    await cubit.close();
  });

  testWidgets('a lone 0 is the box that the button finds missing', (
    tester,
  ) async {
    for (final (draft, box) in [
      (date('0', '12', '1998'), DateBox.day),
      (date('3', '0', ''), DateBox.month),
      // Leaving it would empty it, and take the message away.
      (date('', '0', '1998'), DateBox.month),
    ]) {
      final cubit = await open(tester, draft: draft);
      expect(cubit.submit(), box);
      expect(cubit.state.dateError, DateState.incomplete);
      await cubit.close();
    }
  });

  testWidgets('what cannot be right is refused', (tester) async {
    final cubit = await open(tester);
    cubit.writeDate(DateBox.day, '3');
    expect(cubit.writeDate(DateBox.day, '39'), null);
    expect(cubit.state.draft!.day, '3');
    expect(cubit.state.refusal!.refused, '9');
    expect(cubit.state.yearNotice, false);
    cubit.writeDate(DateBox.month, 'a');
    expect(cubit.state.draft!.month, '');
    expect(cubit.state.refusal!.plays, 2);
    cubit.writeDate(DateBox.year, '3');
    expect(cubit.state.yearNotice, true);
    await tester.pump(OnboardingCubit.noticeStays);
    expect(cubit.state.yearNotice, false);
  });

  testWidgets('a missing day is said at once, until it is corrected', (
    tester,
  ) async {
    final cubit = await open(tester);
    cubit.writeDate(DateBox.day, '30');
    cubit.writeDate(DateBox.month, '2');
    expect(cubit.state.dateError, DateState.noSuchDay);
    expect(cubit.state.dateShakes, 1);
    cubit.writeDate(DateBox.year, '1');
    expect(cubit.state.dateShakes, 1);
    cubit.writeDate(DateBox.day, '3');
    expect(cubit.state.dateError, null);
  });

  testWidgets('29 February waits for the whole year', (tester) async {
    final cubit = await open(tester);
    cubit.writeDate(DateBox.day, '29');
    cubit.writeDate(DateBox.month, '02');
    cubit.writeDate(DateBox.year, '199');
    expect(cubit.state.dateError, null);
    cubit.writeDate(DateBox.year, '1999');
    expect(cubit.state.dateError, DateState.noSuchDay);
    cubit.writeDate(DateBox.year, '199');
    cubit.writeDate(DateBox.year, '1996');
    expect(cubit.state.dateError, null);
  });

  testWidgets('the other mistakes wait for the leaving or the button', (
    tester,
  ) async {
    for (final (draft, wrong, box) in [
      (date('23', '12', ''), DateState.noYear, DateBox.year),
      (date('', '12', ''), DateState.incomplete, DateBox.day),
      (date('23', '', ''), DateState.incomplete, DateBox.month),
      (date('23', '12', '19'), DateState.incomplete, DateBox.year),
      (date('2', '1', '2027'), DateState.outOfRange, DateBox.day),
    ]) {
      final cubit = await open(tester, draft: draft);
      expect(cubit.state.dateError, null);
      cubit.leaveDate();
      expect(cubit.state.dateError, wrong);
      expect(cubit.submit(), box, reason: '$wrong');
      expect(cubit.submit(), box);
      expect(cubit.state.dateShakes, 2);
    }
    expect(saved, isEmpty);
  });

  testWidgets('a lone 0 goes when its box is left, and the button empties', (
    tester,
  ) async {
    final cubit = await open(tester);
    cubit.writeDate(DateBox.day, '0');
    cubit.leaveBox(DateBox.day);
    expect(cubit.state.draft!.day, '');
    cubit.writeDate(DateBox.day, '23');
    cubit.clearDate();
    expect(cubit.state.draft!.day, '');
  });

  testWidgets('saves once, then fades and hands over', (tester) async {
    final slow = Completer<void>();
    final cubit = await open(
      tester,
      draft: date('23', '12', '1998'),
      finish: (about) async {
        saved.add(about);
        await slow.future;
      },
    );
    expect(cubit.submit(), null);
    expect(cubit.submit(), null);
    expect(cubit.state.save, SaveState.saving);
    await tester.pump(OnboardingCubit.slowAfter);
    expect(cubit.state.save, SaveState.slow);
    // Nothing is taken meanwhile.
    cubit.back();
    cubit.clearDate();
    cubit.writeDate(DateBox.day, '1');
    expect(cubit.state.draft, date('23', '12', '1998'));
    slow.complete();
    await tester.pump();
    expect(cubit.state.save, SaveState.saved);
    expect(cubit.state.leaving, false);
    await tester.pump(const Duration(milliseconds: 340));
    expect(cubit.state.leaving, true);
    expect(cubit.state.handedOver, false);
    await tester.pump(const Duration(milliseconds: 200));
    expect(cubit.state.handedOver, true);
    expect(saved.single.birthDate, const BirthDate(1998, 12, 23));
    expect(saved.single.firstName, 'سارة');
    expect(saved.single.gender, Gender.female);
  });

  testWidgets('a failed saving is said and can be tried again', (tester) async {
    final before = Bloc.observer;
    final errors = _Errors();
    Bloc.observer = errors;
    addTearDown(() => Bloc.observer = before);
    var fails = true;
    final cubit = await open(
      tester,
      finish: (about) async {
        if (fails) throw StateError('no');
        saved.add(about);
      },
    );
    cubit.submit();
    await tester.pump();
    expect(cubit.state.save, SaveState.failed);
    expect(errors.errors, hasLength(1));
    fails = false;
    cubit.submit();
    await tester.pump();
    expect(cubit.state.save, SaveState.saved);
    // An empty date is fine.
    expect(saved.single.birthDate, null);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a late writing of the draft is done before the saving', (
    tester,
  ) async {
    final slow = Completer<void>();
    final done = <String>[];
    final cubit = await open(
      tester,
      keep: (draft) async {
        await slow.future;
        done.add('kept');
      },
      finish: (about) async => done.add('saved'),
    );
    cubit.writeDate(DateBox.day, '23');
    cubit.writeDate(DateBox.month, '12');
    cubit.writeDate(DateBox.year, '1998');
    cubit.submit();
    await tester.pump();
    expect(done, isEmpty);
    slow.complete();
    await tester.pump();
    expect(done, ['kept', 'kept', 'kept', 'saved']);
    await tester.pump(const Duration(seconds: 1));
  });
}
