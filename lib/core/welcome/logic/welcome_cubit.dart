import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namaa/core/welcome/logic/welcome_state.dart';
import 'package:namaa/core/welcome/logic/welcome_times.dart';

/// Tells the story of Welcome: which scene shows, when it is done, and what it
/// does by itself for a person who does not touch it.
class WelcomeCubit extends Cubit<WelcomeState> {
  WelcomeCubit({required this.mobile, this.still = false, math.Random? random})
    : _random = random ?? math.Random(),
      super(WelcomeState(opening: !still));

  final bool mobile;

  /// The user asked to reduce motion: nothing moves and nothing goes on by
  /// itself, except a scene that was left unfinished.
  bool still;

  final math.Random _random;
  final _events = StreamController<WelcomeEvent>.broadcast(sync: true);
  Stream<WelcomeEvent> get events => _events.stream;

  /// What the story does by itself. The first touch stops it.
  final _demo = <Timer>{};

  /// What follows a touch or the start of a scene. Leaving the scene stops it.
  final _scene = <Timer>{};
  final _spin = <Timer>{};
  Timer? _next, _quiet, _choice, _race, _hold, _afterRace;
  final _flying = <int>{};
  bool _goesOn = true;
  WelcomeScene? _askedIn;

  static final _hand = WelcomeTimes.hand.inMilliseconds;
  static const _step = 0.072;
  static const _all = [true, true, true];
  static const _none = [false, false, false];
  static const _first = [true, false, false];

  void start() => _open(WelcomeScene.plant, first: true);

  @override
  Future<void> close() {
    _stop();
    unawaited(_events.close());
    return super.close();
  }

  // Moving between the scenes.

  /// Opens a scene from its beginning. One that was not reached yet counts as
  /// going on by one.
  void open(WelcomeScene scene) =>
      scene.index <= state.reached.index ? _open(scene) : go(1);

  /// Goes on or back. Going on before the scene was tried only asks for it the
  /// first time.
  void go(int by) {
    final to = state.scene.step(by);
    if (to == null || state.leaving) return;
    if (by > 0 && to.index > state.reached.index && _askedIn != state.scene) {
      _askedIn = state.scene;
      _events.add(const WelcomeNotYet());
      _buzz(WelcomeBuzz.tick);
      return;
    }
    _open(to);
  }

  void leave() {
    if (state.scene != WelcomeScene.end || state.leaving) return;
    _stop();
    _buzz(WelcomeBuzz.light);
    emit(state.copyWith(leaving: true, hand: null));
  }

  void _open(WelcomeScene scene, {bool first = false}) {
    _stop();
    _askedIn = null;
    _flying.clear();
    if (scene == WelcomeScene.end) _goesOn = false;
    emit(
      WelcomeState(
        scene: scene,
        round: state.round + 1,
        reached: _further(state.reached, scene),
        opening: first && !still,
      ),
    );
    switch (scene) {
      case WelcomeScene.plant:
        _plant(first: first);
      case WelcomeScene.pieces:
        _pieces();
      case WelcomeScene.choose:
        _choose();
      case WelcomeScene.friends:
        _friends();
      case WelcomeScene.offline:
        _offline();
      case WelcomeScene.end:
        _end();
    }
    if (still && scene != WelcomeScene.end) {
      _demo.add(Timer(WelcomeTimes.hand, _completeAlone));
    }
  }

  static WelcomeScene _further(WelcomeScene a, WelcomeScene b) =>
      a.index > b.index ? a : b;

  void _stop() {
    for (final timers in [_demo, _scene, _spin]) {
      _cancel(timers);
    }
    for (final timer in [_next, _quiet, _choice, _race, _hold, _afterRace]) {
      timer?.cancel();
    }
    _race = _hold = _afterRace = null;
  }

  static void _cancel(Set<Timer> timers) {
    for (final timer in timers) {
      timer.cancel();
    }
    timers.clear();
  }

  // Timing.

  void _soon(Duration wait, void Function() run) =>
      _scene.add(Timer(still ? Duration.zero : wait, run));

  void _alone(int ms, void Function() run) {
    if (!still) _demo.add(Timer(Duration(milliseconds: ms), run));
  }

  void _hint(Duration wait, WelcomeHint hint) => _soon(wait, () {
    if (!state.done && state.hint == null) emit(state.copyWith(hint: hint));
  });

  /// The hand goes to [spot] and presses it [wait] later.
  void _show(
    int ms,
    WelcomeTarget spot,
    void Function() run, {
    int wait = 520,
  }) {
    _alone(ms, () => _handTo(spot));
    _alone(ms + wait, () {
      _press();
      run();
    });
  }

  void _handTo(WelcomeTarget spot, {int glide = 480, bool pressed = false}) =>
      emit(
        state.copyWith(
          hand: WelcomeHand(
            spot,
            glide: Duration(milliseconds: glide),
            pressed: pressed,
          ),
        ),
      );

  void _press() {
    emit(state.copyWith(hand: state.hand?.copyWith(pressed: true)));
    _alone(170, () {
      emit(state.copyWith(hand: state.hand?.copyWith(pressed: false)));
    });
  }

  void _noHand() => emit(state.copyWith(hand: null));

  /// The user did something. The hand goes, and the scene ends by itself if
  /// they stop before it is done.
  void _touch() {
    _cancel(_demo);
    if (!state.touched) {
      emit(state.copyWith(touched: true, hand: null, handOnSpace: false));
    }
    _next?.cancel();
    _quiet?.cancel();
    if (state.done) {
      _goOnAfter(WelcomeTimes.onAfterPlay);
    } else {
      _quiet = Timer(WelcomeTimes.quiet, () {
        if (!state.done) _completeAlone();
      });
    }
  }

  /// Something changed, so the scene has to be done again.
  void _again() {
    if (state.done) emit(state.copyWith(done: false));
    _touch();
  }

  void _finish() {
    if (state.done) return;
    emit(
      state.copyWith(
        done: true,
        reached: _further(state.reached, state.scene.step(1) ?? state.scene),
        hint: null,
      ),
    );
    _quiet?.cancel();
    _goOnAfter(
      state.touched
          ? WelcomeTimes.onAfterPlay
          : state.scene == WelcomeScene.plant
          ? WelcomeTimes.onAlonePlant
          : WelcomeTimes.onAlone,
    );
  }

  void _goOnAfter(Duration wait) {
    if (!_goesOn || still || state.scene == WelcomeScene.end) return;
    _next?.cancel();
    _next = Timer(wait, () => _open(state.scene.step(1)!));
  }

  /// Ends the scene for a person who does not.
  void _completeAlone() {
    if (state.done) return;
    switch (state.scene) {
      case WelcomeScene.plant:
        _poke(1);
        if (!state.done) _poke(-1);
      case WelcomeScene.pieces:
        _gather(byHand: false);
      case WelcomeScene.choose:
        if (state.chosen.isNotEmpty) emit(state.copyWith(onlyChosen: true));
        _finish();
      case WelcomeScene.friends:
        for (var i = 0; i < 16; i++) {
          _demo.add(Timer(Duration(milliseconds: i * 240), _run));
        }
      case WelcomeScene.offline:
        if (state.online) return _finish();
        if (state.waiting == 0) _turn(1);
        _setOnline(true);
      case WelcomeScene.end:
        break;
    }
  }

  void _buzz(WelcomeBuzz buzz) => _events.add(WelcomeBuzzed(buzz));

  /// One gesture for the whole scene: a shake or the words that offer it on the
  /// phone, and Space on the computer.
  void wholeScene() {
    switch (state.scene) {
      case WelcomeScene.plant || WelcomeScene.end:
        poke(state.pokes.isOdd ? 1 : -1);
      case WelcomeScene.pieces:
        _again();
        state.loose.isEmpty ? _scatter() : _gather(byHand: true);
      case WelcomeScene.choose:
        _surprise();
      case WelcomeScene.friends:
        run();
      case WelcomeScene.offline:
        setOnline(!state.online);
    }
  }

  // 1. The plant.

  void _plant({required bool first}) {
    if (still) {
      emit(
        state.copyWith(
          done: true,
          reached: _further(state.reached, WelcomeScene.pieces),
        ),
      );
      return;
    }
    var from = Duration.zero;
    if (first) {
      from = WelcomeTimes.plantStart;
      _soon(WelcomeTimes.sown, () {
        _buzz(WelcomeBuzz.light);
        _events.add(const WelcomeSown());
      });
      _soon(WelcomeTimes.words, () => emit(state.copyWith(opening: false)));
    }
    _soon(from + WelcomeTimes.plantReady, () {
      emit(state.copyWith(awakePlant: true));
      if (!state.touched) emit(state.copyWith(hint: WelcomeHint.plant));
    });
    final ms = from.inMilliseconds;
    _show(ms + 5200, WelcomeSpot.plant, () => _poke(1));
    _show(ms + 6300, WelcomeSpot.plant, () => _poke(-1), wait: 260);
  }

  /// 1 pushes the plant to the right, and -1 to the left.
  void poke(int direction) {
    if (state.scene != WelcomeScene.plant && state.scene != WelcomeScene.end) {
      return;
    }
    if (state.leaving) return;
    if (state.scene == WelcomeScene.plant) _touch();
    _poke(direction);
  }

  void _poke(int direction) {
    emit(state.copyWith(pokes: math.min(4, state.pokes + 1)));
    _events.add(WelcomePoked(direction));
    _buzz(state.pokes == 4 ? WelcomeBuzz.light : WelcomeBuzz.tick);
    if (state.scene == WelcomeScene.plant && state.pokes >= 2) _finish();
  }

  // 2. The pieces.

  static const _handOrder = [
    WelcomePiece.training,
    WelcomePiece.tasks,
    WelcomePiece.worship,
    WelcomePiece.dates,
    WelcomePiece.money,
    WelcomePiece.reading,
    WelcomePiece.projects,
    WelcomePiece.habits,
  ];

  void _pieces() {
    if (still) {
      emit(state.copyWith(settled: WelcomePiece.values.toSet()));
      return _finish();
    }
    emit(state.copyWith(loose: WelcomePiece.values.toSet()));
    _hint(WelcomeTimes.piecesHint, WelcomeHint.pieces);
    if (mobile) {
      _alone(_hand, () => _handTo(_handOrder.first, pressed: true));
      for (final (i, piece) in _handOrder.indexed) {
        _alone(_hand + 400 + i * 230, () {
          _handTo(piece, glide: 220, pressed: true);
        });
        _alone(_hand + 580 + i * 230, () => _place(piece, byHand: false));
      }
      _alone(_hand + 2500, _noHand);
    } else {
      final piece = _handOrder.first;
      _alone(_hand, () => _handTo(piece));
      _alone(_hand + 550, () {
        emit(
          state.copyWith(
            hand: state.hand?.copyWith(pressed: true, pulls: true),
          ),
        );
      });
      _alone(_hand + 1350, () {
        emit(state.copyWith(hand: WelcomeHand(piece)));
        _place(piece, byHand: false);
      });
      _alone(_hand + 1900, _noHand);
      _alone(_hand + 2300, () {
        emit(state.copyWith(handOnSpace: true));
        _gather(byHand: false);
      });
      _alone(_hand + 2500, () => emit(state.copyWith(handOnSpace: false)));
    }
  }

  /// The user took hold of a piece, before it is known where it goes.
  void hold(WelcomePiece piece) {
    if (state.loose.contains(piece)) _touch();
  }

  /// The piece goes to its place.
  void place(WelcomePiece piece) {
    if (!state.loose.contains(piece)) return;
    _touch();
    _place(piece, byHand: true);
  }

  void _place(WelcomePiece piece, {required bool byHand}) {
    if (!state.loose.contains(piece)) return;
    emit(state.copyWith(loose: {...state.loose}..remove(piece)));
    if (byHand) _buzz(WelcomeBuzz.tick);
    _soon(WelcomeTimes.settles, () {
      if (state.loose.contains(piece)) return;
      emit(state.copyWith(settled: {...state.settled, piece}));
    });
    if (state.loose.isNotEmpty) return;
    _soon(WelcomeTimes.gathered, () {
      if (state.loose.isNotEmpty || state.told) return;
      if (state.touched || byHand) _buzz(WelcomeBuzz.success);
      _events.add(const WelcomeGathered());
      emit(state.copyWith(told: true));
      _finish();
    });
  }

  void _gather({required bool byHand}) {
    final timers = byHand ? _scene : _demo;
    for (final (i, piece)
        in WelcomePiece.values.where(state.loose.contains).indexed) {
      timers.add(
        Timer(
          WelcomeTimes.betweenPieces * i,
          () => _place(piece, byHand: byHand),
        ),
      );
    }
  }

  void _scatter() {
    _buzz(WelcomeBuzz.medium);
    emit(
      state.copyWith(
        loose: WelcomePiece.values.toSet(),
        settled: {},
        told: false,
        hint: WelcomeHint.pieces,
      ),
    );
  }

  // 3. Choosing.

  void _choose() {
    _hint(WelcomeTimes.hint, WelcomeHint.choose);
    const shown = [
      WelcomePiece.tasks,
      WelcomePiece.worship,
      WelcomePiece.training,
    ];
    for (final (i, piece) in shown.indexed) {
      _show(_hand + i * 760, piece, () {
        emit(state.copyWith(chosen: {...state.chosen, piece}));
      });
    }
    _alone(_hand + 3000, _noHand);
    _alone(_hand + 3400, () {
      emit(state.copyWith(onlyChosen: true));
      _finish();
    });
  }

  /// Chooses a piece or leaves it. While only the chosen ones show, all come
  /// back first.
  void choose(WelcomePiece piece) {
    if (state.scene != WelcomeScene.choose) return;
    _cancel(_spin);
    _again();
    final chosen = {...state.chosen};
    if (!chosen.remove(piece) && !state.onlyChosen) chosen.add(piece);
    emit(state.copyWith(chosen: chosen, onlyChosen: false));
    _buzz(WelcomeBuzz.light);
    _choiceRests();
  }

  void _surprise() {
    _again();
    _choice?.cancel();
    _cancel(_spin);
    var turn = 0;
    void spin() {
      final many = (turn < 6 ? 1 : 3) + _random.nextInt(3);
      final any = [...WelcomePiece.values]..shuffle(_random);
      emit(state.copyWith(chosen: any.take(many).toSet(), onlyChosen: false));
      _buzz(WelcomeBuzz.tick);
      if (++turn < 7) {
        _spin.add(Timer(Duration(milliseconds: 90 + turn * 22), spin));
      } else {
        _choiceRests();
      }
    }

    spin();
  }

  void _choiceRests() {
    _choice?.cancel();
    _choice = Timer(
      still ? WelcomeTimes.choiceRestsStill : WelcomeTimes.choiceRests,
      () {
        if (state.chosen.isEmpty) return;
        emit(state.copyWith(onlyChosen: true));
        _finish();
      },
    );
  }

  // 4. Friends and the race.

  void _friends() {
    emit(state.copyWith(project: _first));
    _hint(WelcomeTimes.hint, WelcomeHint.friends);
    _show(_hand, WelcomeRacer.sara, () => _befriend(WelcomeRacer.sara));
    _alone(_hand + 1400, () => _handTo(WelcomePiece.training));
    for (var i = 0; i < 14; i++) {
      _alone(_hand + 1900 + i * 250, () {
        _press();
        if (!mobile) {
          emit(state.copyWith(handOnSpace: true));
          _alone(110, () => emit(state.copyWith(handOnSpace: false)));
        }
        _run();
      });
    }
    _alone(_hand + 5500, _noHand);
  }

  /// Takes a friend into the race, or out of it. A third takes the place of the
  /// first.
  void befriend(WelcomeRacer friend) {
    if (state.scene != WelcomeScene.friends) return;
    _again();
    _buzz(WelcomeBuzz.light);
    _befriend(friend);
  }

  void _befriend(WelcomeRacer friend) {
    final friends = [...state.friends];
    if (!friends.remove(friend)) friends.add(friend);
    if (friends.length > 2) friends.removeAt(0);
    _resetRace();
    emit(state.copyWith(friends: friends, hint: WelcomeHint.race));
    _soon(const Duration(milliseconds: 500), () {
      emit(state.copyWith(project: [true, state.friends.isNotEmpty, false]));
    });
  }

  void _resetRace() {
    _race?.cancel();
    _race = null;
    emit(state.copyWith(race: {}, winner: null));
  }

  /// One step of the user. The first one starts the race, and the first one
  /// after a race starts another.
  void run() {
    if (state.scene != WelcomeScene.friends) return;
    if (state.winner == null) {
      _touch();
    } else {
      if (_afterRace?.isActive ?? false) return;
      _again();
      _resetRace();
    }
    _run(byHand: true);
  }

  /// Steps as long as the finger stays.
  void holdRun() {
    run();
    _hold?.cancel();
    _hold = Timer.periodic(WelcomeTimes.holdStep, (_) => run());
  }

  void letGo() => _hold?.cancel();

  void _run({bool byHand = false}) {
    if (state.winner != null) return;
    if (_race == null) {
      // The first friend needs about 4.7 seconds, and the second 5.4.
      final pace = {
        for (final (i, friend) in state.friends.indexed)
          friend: 0.12 / (4.7 + i * 0.7),
      };
      _race = Timer.periodic(WelcomeTimes.friendStep, (_) {
        for (final MapEntry(key: friend, value: step) in pace.entries) {
          _advance(friend, step * (0.5 + _random.nextDouble()));
        }
      });
    }
    _events.add(const WelcomeRan());
    if (byHand) _buzz(WelcomeBuzz.tick);
    _advance(WelcomeRacer.me, _step);
  }

  void _advance(WelcomeRacer racer, double by) {
    if (state.winner != null) return;
    final at = math.min(1.0, (state.race[racer] ?? 0) + by);
    emit(state.copyWith(race: {...state.race, racer: at}));
    if (at < 1) return;
    _race?.cancel();
    _race = null;
    _afterRace = Timer(WelcomeTimes.afterRace, () {});
    emit(state.copyWith(winner: racer, project: _all));
    if (racer == WelcomeRacer.me) {
      _buzz(WelcomeBuzz.success);
      _events.add(const WelcomeWon());
    }
    _finish();
  }

  /// Marks a task of the shared project, just to try.
  void tickProject(int task) {
    if (state.scene != WelcomeScene.friends) return;
    _touch();
    emit(state.copyWith(project: _turned(state.project, task)));
    _buzz(WelcomeBuzz.light);
  }

  static List<bool> _turned(List<bool> tasks, int task) => [
    for (final (i, ticked) in tasks.indexed) i == task ? !ticked : ticked,
  ];

  // 5. Without the internet.

  void _offline() {
    emit(state.copyWith(here: _first, there: _first));
    _hint(WelcomeTimes.hint, WelcomeHint.tick);
    _show(_hand, WelcomeSpot.task, () => _tick(1));
    _show(
      _hand + 1800,
      WelcomeSpot.internet,
      () => _setOnline(true),
      wait: 700,
    );
    _alone(_hand + 3600, _noHand);
  }

  /// Marks a task on the device of the user, or takes the mark back.
  void tick(int task) {
    if (state.scene != WelcomeScene.offline) return;
    _again();
    _buzz(WelcomeBuzz.light);
    _tick(task);
  }

  void _turn(int task) => emit(state.copyWith(here: _turned(state.here, task)));

  void _tick(int task) {
    _turn(task);
    if (state.online) return _send();
    emit(
      state.copyWith(
        hint: state.waiting > 0 ? WelcomeHint.internet : WelcomeHint.tick,
      ),
    );
  }

  /// The sign in the scene. The connection of the device moves it too.
  void setOnline(bool online) {
    if (state.scene != WelcomeScene.offline || state.online == online) return;
    _again();
    _buzz(WelcomeBuzz.light);
    _setOnline(online);
  }

  void _setOnline(bool online) {
    if (state.online == online) return;
    emit(state.copyWith(online: online, told: false));
    if (!online) {
      emit(state.copyWith(hint: WelcomeHint.tick));
    } else if (state.waiting == 0) {
      emit(state.copyWith(told: true, hint: null));
    } else {
      emit(state.copyWith(hint: null));
      _soon(WelcomeTimes.sendLead, _send);
    }
  }

  void _send() {
    if (!state.online) return;
    final waiting = [
      for (var i = 0; i < _none.length; i++)
        if (state.here[i] != state.there[i] && !_flying.contains(i)) i,
    ];
    for (final (n, task) in waiting.indexed) {
      _flying.add(task);
      _soon(WelcomeTimes.betweenSends * n, () {
        _events.add(WelcomeSent(task));
        _soon(WelcomeTimes.flight, () => _arrive(task));
      });
    }
  }

  void _arrive(int task) {
    _flying.remove(task);
    emit(
      state.copyWith(
        there: [
          for (final (i, ticked) in state.there.indexed)
            i == task ? state.here[i] : ticked,
        ],
      ),
    );
    if (state.touched) _buzz(WelcomeBuzz.tick);
    if (state.waiting > 0 || !state.online) return;
    if (state.touched) _buzz(WelcomeBuzz.success);
    emit(state.copyWith(told: true));
    _finish();
  }

  // 6. The end.

  void _end() {
    emit(state.copyWith(pokes: 2, awakePlant: still));
    if (still) return;
    for (var i = 0; i < WelcomePiece.values.length; i++) {
      _soon(
        WelcomeTimes.orbit + WelcomeTimes.betweenServices * i,
        () => _buzz(WelcomeBuzz.tick),
      );
    }
    _soon(WelcomeTimes.startReady, () {
      _buzz(WelcomeBuzz.success);
      _events.add(const WelcomeReady());
      emit(state.copyWith(awakePlant: true));
    });
  }
}
