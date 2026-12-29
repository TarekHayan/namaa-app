import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/core/welcome/logic/welcome_cubit.dart';
import 'package:namaa/core/welcome/logic/welcome_state.dart';

const _ms = Duration(milliseconds: 1);

/// The story with a clock that the test holds.
class _Story {
  _Story(this.tester, {bool mobile = true, bool still = false})
    : cubit = WelcomeCubit(mobile: mobile, still: still, random: Random(7)) {
    cubit.events.listen(events.add);
    cubit.start();
  }

  final WidgetTester tester;
  final WelcomeCubit cubit;
  final events = <WelcomeEvent>[];

  WelcomeState get now => cubit.state;
  List<WelcomeBuzz> get buzzes => [
    for (final event in events)
      if (event is WelcomeBuzzed) event.buzz,
  ];
  int count<T>() => events.whereType<T>().length;

  Future<void> wait(int ms) => tester.pump(_ms * ms);

  /// Goes to [scene] as someone who does not try what is before it.
  Future<void> skipTo(WelcomeScene scene) async {
    while (now.scene != scene) {
      cubit.go(1);
    }
    events.clear();
    await wait(1);
  }

  Future<void> end() async {
    await cubit.close();
    await tester.pump();
  }
}

void main() {
  group('going on', () {
    testWidgets('is asked for once, then allowed', (tester) async {
      final story = _Story(tester);
      story.cubit.go(1);
      expect(story.now.scene, WelcomeScene.plant);
      expect(story.count<WelcomeNotYet>(), 1);
      expect(story.buzzes, [WelcomeBuzz.tick]);
      story.cubit.go(1);
      expect(story.now.scene, WelcomeScene.pieces);
      expect(story.count<WelcomeNotYet>(), 1);
      await story.end();
    });

    testWidgets('is free to a scene that was reached before', (tester) async {
      final story = _Story(tester);
      await story.skipTo(WelcomeScene.friends);
      story.cubit.open(WelcomeScene.pieces);
      expect(story.now.scene, WelcomeScene.pieces);
      story.cubit.open(WelcomeScene.friends);
      expect(story.now.scene, WelcomeScene.friends);
      expect(story.count<WelcomeNotYet>(), 0);
      story.cubit.open(WelcomeScene.end);
      expect(story.now.scene, WelcomeScene.friends);
      expect(story.count<WelcomeNotYet>(), 1);
      await story.end();
    });

    testWidgets('back starts the scene again, and stops at the first', (
      tester,
    ) async {
      final story = _Story(tester);
      await story.skipTo(WelcomeScene.choose);
      story.cubit.choose(WelcomePiece.money);
      final round = story.now.round;
      story.cubit
        ..go(-1)
        ..go(1);
      expect(story.now.round, round + 2);
      expect(story.now.chosen, isEmpty);
      story.cubit
        ..go(-1)
        ..go(-1)
        ..go(-1);
      expect(story.now.scene, WelcomeScene.plant);
      await story.end();
    });

    testWidgets('is offered as soon as a scene is done', (tester) async {
      final story = _Story(tester);
      await story.wait(3600);
      expect(story.now.hint, WelcomeHint.plant);
      story.cubit.poke(1);
      expect(story.now.done, isFalse);
      story.cubit.poke(1);
      expect(story.now.done, isTrue);
      expect(story.now.hint, isNull);
      story.cubit.go(1);
      expect(story.now.scene, WelcomeScene.pieces);
      await story.end();
    });
  });

  group('by itself', () {
    testWidgets('the story reaches the end in about a minute', (tester) async {
      for (final mobile in [true, false]) {
        final story = _Story(tester, mobile: mobile);
        final seen = <WelcomeScene>{};
        var ms = 0;
        while (story.now.scene != WelcomeScene.end && ms < 90000) {
          seen.add(story.now.scene);
          await story.wait(20);
          ms += 20;
        }
        expect(seen, hasLength(5));
        expect(ms, inInclusiveRange(50000, 70000));
        await story.wait(60000);
        expect(story.now.scene, WelcomeScene.end);
        // Only the plant, the race and the end are felt.
        expect(story.buzzes, isNot(contains(WelcomeBuzz.medium)));
        await story.end();
      }
    });

    testWidgets('the hand shows after six seconds and goes at a touch', (
      tester,
    ) async {
      final story = _Story(tester);
      await story.skipTo(WelcomeScene.choose);
      await story.wait(5900);
      expect(story.now.hand, isNull);
      await story.wait(200);
      expect(story.now.hand?.spot, WelcomePiece.tasks);
      await story.wait(600);
      expect(story.now.chosen, {WelcomePiece.tasks});
      story.cubit.choose(WelcomePiece.money);
      expect(story.now.hand, isNull);
      await story.wait(1600);
      expect(story.now.chosen, {WelcomePiece.tasks, WelcomePiece.money});
      await story.end();
    });

    testWidgets('a scene that was tried and left completes itself', (
      tester,
    ) async {
      final story = _Story(tester);
      await story.skipTo(WelcomeScene.pieces);
      story.cubit.place(WelcomePiece.money);
      await story.wait(6900);
      expect(story.now.loose, hasLength(7));
      await story.wait(1500);
      expect(story.now.loose, isEmpty);
      expect(story.now.done, isTrue);
      await story.wait(8000);
      expect(story.now.scene, WelcomeScene.pieces);
      await story.wait(1100);
      expect(story.now.scene, WelcomeScene.choose);
      await story.end();
    });

    testWidgets('it does not go on after the end was seen', (tester) async {
      final story = _Story(tester);
      await story.skipTo(WelcomeScene.end);
      story.cubit.open(WelcomeScene.plant);
      story.cubit
        ..poke(1)
        ..poke(1);
      await story.wait(20000);
      expect(story.now.scene, WelcomeScene.plant);
      await story.end();
    });
  });

  group('the pieces', () {
    testWidgets('are gathered by one gesture, and scattered by the next', (
      tester,
    ) async {
      final story = _Story(tester);
      await story.skipTo(WelcomeScene.pieces);
      story.cubit.wholeScene();
      await story.wait(1100);
      expect(story.now.settled, hasLength(8));
      expect(story.now.told, isTrue);
      expect(story.buzzes.last, WelcomeBuzz.success);
      story.cubit.wholeScene();
      expect(story.now.loose, hasLength(8));
      expect(story.now.done, isFalse);
      expect(story.now.told, isFalse);
      expect(story.buzzes.last, WelcomeBuzz.medium);
      await story.end();
    });
  });

  group('choosing', () {
    testWidgets('rests before only the chosen ones show', (tester) async {
      final story = _Story(tester);
      await story.skipTo(WelcomeScene.choose);
      story.cubit
        ..choose(WelcomePiece.money)
        ..choose(WelcomePiece.tasks);
      await story.wait(1600);
      expect(story.now.onlyChosen, isFalse);
      await story.wait(200);
      expect(story.now.onlyChosen, isTrue);
      expect(story.now.done, isTrue);

      story.cubit.choose(WelcomePiece.money);
      expect(story.now.onlyChosen, isFalse);
      expect(story.now.done, isFalse);
      expect(story.now.chosen, {WelcomePiece.tasks});

      story.cubit.choose(WelcomePiece.tasks);
      await story.wait(2000);
      expect(story.now.done, isFalse, reason: 'nothing is chosen');
      await story.end();
    });

    testWidgets('is done for the user in seven turns', (tester) async {
      final story = _Story(tester);
      await story.skipTo(WelcomeScene.choose);
      story.cubit.wholeScene();
      await story.wait(1200);
      expect(story.buzzes, List.filled(7, WelcomeBuzz.tick));
      expect(story.now.chosen.length, inInclusiveRange(3, 5));
      await story.wait(1800);
      expect(story.now.onlyChosen, isTrue);
      await story.end();
    });
  });

  group('the race', () {
    testWidgets('takes 14 steps, alone or not', (tester) async {
      final story = _Story(tester);
      await story.skipTo(WelcomeScene.friends);
      for (var i = 0; i < 13; i++) {
        story.cubit.run();
      }
      expect(story.now.winner, isNull);
      story.cubit.run();
      expect(story.now.winner, WelcomeRacer.me);
      expect(story.now.project, [true, true, true]);
      expect(story.buzzes.last, WelcomeBuzz.success);

      story.cubit.run();
      expect(story.now.winner, WelcomeRacer.me, reason: 'the flag still waves');
      await story.wait(1000);
      story.cubit.run();
      expect(story.now.winner, isNull);
      expect(story.now.race[WelcomeRacer.me], closeTo(0.072, 0.001));
      expect(story.now.done, isFalse);
      await story.end();
    });

    testWidgets('is lost to a friend who is not hurried', (tester) async {
      final story = _Story(tester);
      await story.skipTo(WelcomeScene.friends);
      story.cubit
        ..befriend(WelcomeRacer.sara)
        ..run();
      await story.wait(5600);
      expect(story.now.winner, WelcomeRacer.sara);
      expect(story.now.done, isTrue);
      await story.end();
    });

    testWidgets('has two friends at most', (tester) async {
      final story = _Story(tester);
      await story.skipTo(WelcomeScene.friends);
      WelcomeRacer.friends.forEach(story.cubit.befriend);
      expect(story.now.friends, [WelcomeRacer.marwan, WelcomeRacer.laila]);
      story.cubit.befriend(WelcomeRacer.laila);
      expect(story.now.friends, [WelcomeRacer.marwan]);
      await story.end();
    });

    testWidgets('goes on while the finger stays', (tester) async {
      final story = _Story(tester);
      await story.skipTo(WelcomeScene.friends);
      story.cubit.holdRun();
      await story.wait(660);
      story.cubit.letGo();
      await story.wait(2000);
      expect(story.count<WelcomeRan>(), 4);
      await story.end();
    });
  });

  group('without the internet', () {
    testWidgets('a mark waits, and leaves when it comes back', (tester) async {
      final story = _Story(tester);
      await story.skipTo(WelcomeScene.offline);
      await story.wait(700);
      expect(story.now.hint, WelcomeHint.tick);
      story.cubit
        ..tick(1)
        ..tick(2);
      expect(story.now.waiting, 2);
      expect(story.now.hint, WelcomeHint.internet);
      story.cubit.setOnline(true);
      await story.wait(330);
      expect(story.count<WelcomeSent>(), 1);
      expect(story.now.there, [true, false, false]);
      await story.wait(170);
      expect(story.count<WelcomeSent>(), 2);
      await story.wait(600);
      expect(story.now.there, [true, true, true]);
      expect(story.now.told, isTrue);
      expect(story.now.done, isTrue);
      expect(story.buzzes.last, WelcomeBuzz.success);
      await story.end();
    });

    testWidgets('a mark goes at once with internet', (tester) async {
      final story = _Story(tester);
      await story.skipTo(WelcomeScene.offline);
      story.cubit
        ..setOnline(true)
        ..tick(2);
      await story.wait(1);
      expect(story.count<WelcomeSent>(), 1);
      await story.wait(600);
      expect(story.now.there, [true, false, true]);
      await story.end();
    });
  });

  group('with less motion', () {
    testWidgets('nothing goes on by itself', (tester) async {
      final story = _Story(tester, still: true);
      expect(story.now.done, isTrue);
      expect(story.now.opening, isFalse);
      await story.wait(60000);
      expect(story.now.scene, WelcomeScene.plant);
      story.cubit.go(1);
      await story.wait(1);
      expect(story.now.loose, isEmpty);
      expect(story.now.done, isTrue);
      await story.wait(60000);
      expect(story.now.scene, WelcomeScene.pieces);
      await story.end();
    });

    testWidgets('a scene that is not done completes itself, with no hand', (
      tester,
    ) async {
      final story = _Story(tester, still: true);
      await story.skipTo(WelcomeScene.offline);
      await story.wait(5900);
      expect(story.now.done, isFalse);
      await story.wait(200);
      await story.wait(1);
      await story.wait(1);
      await story.wait(1);
      expect(story.now.done, isTrue);
      expect(story.now.hand, isNull);
      await story.end();
    });
  });

  testWidgets('it leaves from the end only, once', (tester) async {
    final story = _Story(tester);
    story.cubit.leave();
    expect(story.now.leaving, isFalse);
    await story.skipTo(WelcomeScene.end);
    story.cubit
      ..leave()
      ..leave()
      ..go(-1);
    expect(story.now.leaving, isTrue);
    expect(story.now.scene, WelcomeScene.end);
    expect(story.buzzes, [WelcomeBuzz.light]);
    await story.end();
  });
}
