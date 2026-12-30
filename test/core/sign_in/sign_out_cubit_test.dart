import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/core/sign_in/logic/sign_out_cubit.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/sync/sync_cubit.dart';

import '../../support/app_host.dart';

class _Setup {
  _Setup(WidgetTester tester, {int unsent = 0, SyncStage? stage}) {
    sync
      ..at(stage ?? SyncStage.upToDate)
      ..left(unsent);
    cubit = SignOutCubit(sync, account);
    addTearDown(() => unawaited(cubit.close()));
    addTearDown(account.close);
  }

  final someone = SomeAccount();
  late final sync = someone.sync;
  late final account = TestAccount(SignedIn(someone));
  late final SignOutCubit cubit;

  SignOutState get state => cubit.state;
}

Future<void> _wait(WidgetTester tester, int ms) async {
  await tester.pump(Duration(milliseconds: ms));
  await tester.pump();
}

/// What the synchronization says reaches the question.
Future<void> _left(WidgetTester tester, _Setup setup, int unsent) async {
  setup.sync.left(unsent);
  await tester.pump();
}

Future<void> _stage(WidgetTester tester, _Setup setup, SyncStage stage) async {
  setup.sync.at(stage);
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('nothing unsent: it leaves after the plant fell asleep', (
    tester,
  ) async {
    final setup = _Setup(tester);
    expect(setup.state.line, SignOutLine.allHere);
    setup.cubit.confirm(still: false);
    expect(setup.state.phase, SignOutPhase.leaving);
    await _wait(tester, 880);
    expect(setup.account.outs, 0);
    await _wait(tester, 40);
    expect(setup.state.phase, SignOutPhase.gone);
    expect(setup.account.outs, 1);
    expect(setup.sync.tries, 0);
  });

  testWidgets('without motion it leaves at once', (tester) async {
    final setup = _Setup(tester);
    setup.cubit.confirm(still: true);
    expect(setup.account.outs, 1);
  });

  testWidgets('the case and the number follow the account before the press', (
    tester,
  ) async {
    final setup = _Setup(tester, unsent: 3, stage: SyncStage.waiting);
    expect(setup.state.line, SignOutLine.offline);
    await _stage(tester, setup, SyncStage.working);
    expect(setup.state.line, SignOutLine.savesFirst);
    await _left(tester, setup, 2);
    expect(setup.state.count, 2);
    await _stage(tester, setup, SyncStage.failing);
    expect(setup.state.line, SignOutLine.offline);
    await _stage(tester, setup, SyncStage.signInAgain);
    expect(setup.state.line, SignOutLine.offline);
    await _left(tester, setup, 0);
    expect(setup.state.line, SignOutLine.allHere);
    expect(setup.state.phase, SignOutPhase.asking);
  });

  testWidgets('cut off from the start: it leaves at once', (tester) async {
    final setup = _Setup(tester, unsent: 2, stage: SyncStage.waiting);
    setup.cubit.confirm(still: false);
    expect(setup.state.phase, SignOutPhase.leaving);
    expect(setup.sync.tries, 0);
    await _wait(tester, 900);
    expect(setup.account.outs, 1);
  });

  testWidgets('up to 3: each number stays 900, with a drop at 260', (
    tester,
  ) async {
    final setup = _Setup(tester, unsent: 2);
    setup.cubit.confirm(still: false);
    await tester.pump();
    expect(setup.sync.tries, 1);
    expect(setup.state.line, SignOutLine.saving);
    await _wait(tester, 240);
    expect(setup.state.drops, 0);
    await _wait(tester, 40);
    expect(setup.state.drops, 1);
    // Everything goes out at once.
    await _left(tester, setup, 0);
    expect(setup.state.count, 2);
    await _wait(tester, 640);
    expect((setup.state.count, setup.state.line), (1, SignOutLine.saving));
    await _wait(tester, 260);
    expect(setup.state.drops, 2);
    await _wait(tester, 660);
    expect(setup.state.line, SignOutLine.allSaved);
    expect(setup.state.phase, SignOutPhase.saved);
    await _wait(tester, 640);
    expect(setup.state.phase, SignOutPhase.saved);
    await _wait(tester, 80);
    expect(setup.state.phase, SignOutPhase.leaving);
    expect(setup.account.outs, 0);
    await _wait(tester, 900);
    expect(setup.account.outs, 1);
  });

  testWidgets('one only is said without a number', (tester) async {
    final setup = _Setup(tester, unsent: 1, stage: SyncStage.working);
    setup.cubit.confirm(still: false);
    expect(setup.state.line, SignOutLine.savingOnly);
    await _left(tester, setup, 0);
    await _wait(tester, 900);
    expect(setup.state.line, SignOutLine.allSaved);
    unawaited(setup.cubit.close());
  });

  testWidgets('more than 3: the real number, and a drop every 900', (
    tester,
  ) async {
    final setup = _Setup(tester, unsent: 14);
    setup.cubit.confirm(still: false);
    await _wait(tester, 270);
    expect(setup.state.drops, 1);
    await _left(tester, setup, 9);
    expect(setup.state.count, 9);
    await _wait(tester, 900);
    expect(setup.state.drops, 2);
    await _left(tester, setup, 2);
    expect(setup.state.count, 2);
    await _left(tester, setup, 0);
    expect(setup.state.line, SignOutLine.allSaved);
    await _wait(tester, 900);
    expect(setup.state.drops, 2);
    await _wait(tester, 900);
    expect(setup.account.outs, 1);
  });

  for (final stage in [
    SyncStage.waiting,
    SyncStage.failing,
    SyncStage.signInAgain,
  ]) {
    testWidgets('$stage while saving: the question returns', (tester) async {
      final setup = _Setup(tester, unsent: 14);
      setup.cubit.confirm(still: false);
      await _left(tester, setup, 5);
      await _stage(tester, setup, stage);
      expect(setup.state.phase, SignOutPhase.asking);
      expect(setup.state.line, SignOutLine.offline);
      expect((setup.state.count, setup.state.returns), (5, 1));
      // It stays so when the server is reached again.
      await _stage(tester, setup, SyncStage.working);
      expect(setup.state.line, SignOutLine.offline);
      setup.cubit.confirm(still: false);
      expect(setup.state.phase, SignOutPhase.leaving);
      await _wait(tester, 900);
      expect(setup.account.outs, 1);
    });
  }

  testWidgets('a failure waits until the number was read', (tester) async {
    final setup = _Setup(tester, unsent: 3);
    setup.cubit.confirm(still: false);
    await _left(tester, setup, 2);
    await _stage(tester, setup, SyncStage.waiting);
    expect((setup.state.phase, setup.state.count), (SignOutPhase.saving, 3));
    await _wait(tester, 900);
    expect((setup.state.phase, setup.state.count), (SignOutPhase.saving, 2));
    await _wait(tester, 900);
    expect((setup.state.phase, setup.state.count), (SignOutPhase.asking, 2));
    expect(setup.state.returns, 1);
  });

  testWidgets('what the server refused brings the question back', (
    tester,
  ) async {
    final setup = _Setup(tester, unsent: 5);
    setup.cubit.confirm(still: false);
    await tester.pump();
    await _left(tester, setup, 2);
    await _stage(tester, setup, SyncStage.refused);
    expect(setup.state.phase, SignOutPhase.asking);
    expect((setup.state.line, setup.state.count), (SignOutLine.offline, 2));
  });

  testWidgets('what was refused is said at once, and not tried', (
    tester,
  ) async {
    final setup = _Setup(tester, unsent: 1, stage: SyncStage.refused);
    expect((setup.state.line, setup.state.count), (SignOutLine.offline, 1));
    // Something new can still be saved.
    await _left(tester, setup, 2);
    await _stage(tester, setup, SyncStage.working);
    expect(setup.state.line, SignOutLine.savesFirst);
    await _left(tester, setup, 1);
    await _stage(tester, setup, SyncStage.refused);
    expect(setup.state.line, SignOutLine.offline);
    setup.cubit.confirm(still: false);
    expect(setup.state.phase, SignOutPhase.leaving);
    expect(setup.sync.tries, 0);
    await _wait(tester, 900);
    expect(setup.account.outs, 1);
  });

  testWidgets('a round that ends with more to send goes on', (tester) async {
    final setup = _Setup(tester, unsent: 5);
    setup.cubit.confirm(still: false);
    await tester.pump();
    await _stage(tester, setup, SyncStage.upToDate);
    expect(setup.state.phase, SignOutPhase.saving);
    await _left(tester, setup, 0);
    expect(setup.state.phase, SignOutPhase.saved);
    unawaited(setup.cubit.close());
  });

  testWidgets('leaving the question while saving stops it', (tester) async {
    final setup = _Setup(tester, unsent: 2);
    setup.cubit.confirm(still: false);
    unawaited(setup.cubit.close());
    await _wait(tester, 5000);
    expect(setup.account.outs, 0);
  });

  testWidgets('after all is saved a press does nothing', (tester) async {
    final setup = _Setup(tester, unsent: 9);
    setup.cubit.confirm(still: false);
    await _left(tester, setup, 0);
    setup.cubit.confirm(still: true);
    expect(setup.account.outs, 0);
    unawaited(setup.cubit.close());
  });
}
