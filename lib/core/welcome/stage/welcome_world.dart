import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:namaa/app/theme/identity_tokens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/widgets/namaa_plant.dart';
import 'package:namaa/core/welcome/logic/welcome_state.dart';
import 'package:namaa/core/welcome/logic/welcome_times.dart';
import 'package:namaa/core/welcome/stage/welcome_look.dart';
import 'package:namaa/core/welcome/stage/welcome_plan.dart';

/// Something on the stage that moves from place to place.
class WelcomeBody extends ChangeNotifier {
  WelcomePose pose = const WelcomePose(Rect.zero, scale: 0.1);
  double opacity = 0;

  WelcomePose _from = const WelcomePose(Rect.zero);
  WelcomePose? _to;
  double _start = 0, _length = 0;
  Curve _curve = NamaaMotion.easeEnter;
  double _shownFrom = 0, _shownTo = 0, _shownStart = 0;

  /// The share of the press down of something that settled. Below 0 it waits.
  double? _landed;

  /// The place it is in, or is going to.
  WelcomePose get target => _to ?? pose;

  void _go(
    WelcomePose to, {
    required double now,
    double opacity = 1,
    int ms = 640,
    int wait = 0,
    Curve curve = NamaaMotion.easeEnter,
    bool jump = false,
  }) {
    if (jump) {
      pose = to;
      _to = null;
      this.opacity = _shownTo = opacity;
      _shownStart = -1;
      return;
    }
    if (target != to) {
      _from = pose;
      _to = to;
      _start = now + wait;
      _length = ms.toDouble();
      _curve = curve;
    }
    _show(opacity, now: now, wait: wait);
  }

  void _show(double to, {required double now, int wait = 0}) {
    if (_shownTo == to) return;
    _shownFrom = opacity;
    _shownTo = to;
    _shownStart = now + wait;
  }

  /// The small press down of something that settled.
  double get landing {
    final t = _landed;
    if (t == null || t < 0) return 1;
    const low = 0.035, turn = 0.35;
    return t < turn
        ? 1 - low * NamaaMotion.easeEnter.transform(t / turn)
        : 1 -
              low *
                  (1 -
                      NamaaMotion.easeEnter.transform((t - turn) / (1 - turn)));
  }

  bool _step(double now, double dt) {
    var moving = false;
    if (_to case final to?) {
      moving = true;
      final t = ((now - _start) / _length).clamp(0.0, 1.0);
      if (now >= _start) {
        pose = WelcomePose.lerp(_from, to, _curve.transform(t));
      }
      if (t == 1) {
        pose = to;
        _to = null;
      }
    }
    if (opacity != _shownTo) {
      moving = true;
      final t = ((now - _shownStart) / 360).clamp(0.0, 1.0);
      opacity = _shownFrom + (_shownTo - _shownFrom) * Curves.ease.transform(t);
    }
    if (_landed case final landed?) {
      moving = true;
      final t = landed + dt * 1000 / 360;
      _landed = t < 1 ? t : null;
    }
    if (moving) notifyListeners();
    return moving;
  }
}

/// A piece that is not in its place: it floats, and gives way to the mouse.
class _Loose {
  _Loose(this.order, this.home, this.sizeFrom, this.since);

  final int order;
  WelcomePose home;
  final Size sizeFrom;
  final double since;
  Offset at = Offset.zero;
  Offset speed = Offset.zero;
  double scale = 0.15;
  bool held = false;

  /// The hand of the demo pulls it: from where, to where and since when.
  (Offset, Offset, double)? pull;
}

/// One thing that is drawn over the stage and goes.
sealed class WelcomeSpark {
  WelcomeSpark(this.start, this.length);

  final double start;
  final double length;
}

class WelcomeSeed extends WelcomeSpark {
  WelcomeSeed(double start, this.ground, this.fall) : super(start, 900);
  final Offset ground;
  final double fall;
}

class WelcomeRing extends WelcomeSpark {
  WelcomeRing(super.start, super.length, this.at, this.grows);
  final Offset at;
  final double grows;
}

class WelcomeLeaf extends WelcomeSpark {
  WelcomeLeaf(
    super.start,
    super.length,
    this.at,
    this.by,
    this.turn,
    this.color,
  );
  final Offset at;
  final Offset by;
  final double turn;

  /// One of three, by its number.
  final int color;
}

class WelcomeDot extends WelcomeSpark {
  WelcomeDot(double start, this.from, this.to)
    : super(start, WelcomeTimes.flight.inMilliseconds.toDouble());
  final Offset from;
  final Offset to;
}

/// The small world of the stage: where everything is now, and how it moves.
///
/// It works only while something moves.
class WelcomeWorld {
  WelcomeWorld(TickerProvider vsync) {
    _ticker = vsync.createTicker(_onTick);
  }

  late final Ticker _ticker;
  final _random = math.Random();
  Duration _last = Duration.zero;

  /// Milliseconds that the world has lived.
  double now = 0;

  /// The user asked to reduce motion: everything jumps to its place.
  bool still = false;

  late WelcomePlan plan;
  WelcomeState _state = const WelcomeState();

  final Map<WelcomePiece, WelcomeBody> pieces = {
    for (final piece in WelcomePiece.values) piece: WelcomeBody(),
  };

  /// The tasks on the drawn computer.
  final WelcomeBody secondTasks = WelcomeBody();
  final Map<WelcomePiece, _Loose> _loose = {};

  /// The piece that lies over the others, and whether it is near its place.
  final ValueNotifier<WelcomePiece?> held = ValueNotifier(null);
  final ValueNotifier<bool> near = ValueNotifier(false);

  /// Drawn over everything.
  final List<WelcomeSpark> sparks = [];
  final WelcomeChanges sparksChanged = WelcomeChanges();

  /// The mouse over the stage of the computer.
  Offset? mouse;

  /// How the phone is held, from -1 to 1 on each side.
  Offset _tiltTo = Offset.zero;
  final ValueNotifier<Offset> tilt = ValueNotifier(Offset.zero);

  final WelcomePlantMotion plant = WelcomePlantMotion();
  final WelcomeOrbit orbit = WelcomeOrbit();

  void dispose() {
    _ticker.dispose();
    for (final body in [...pieces.values, secondTasks]) {
      body.dispose();
    }
    for (final notifier in [held, near, sparksChanged, tilt, plant, orbit]) {
      notifier.dispose();
    }
  }

  void wake() {
    if (still || _ticker.isActive) return;
    _last = Duration.zero;
    _ticker.start();
  }

  void _onTick(Duration elapsed) {
    final passed = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (!step(passed)) _ticker.stop();
  }

  /// Moves everything by [seconds]. False when nothing is left to move.
  @visibleForTesting
  bool step(double seconds) {
    // A stop of the device must not throw the pieces away.
    final dt = math.min(0.032, seconds);
    now += seconds * 1000;
    var live = false;

    final eased = Offset.lerp(tilt.value, _tiltTo, _share(0.12, dt))!;
    if ((eased - _tiltTo).distance > 0.001) {
      tilt.value = eased;
      live = true;
    }
    if (_loose.isNotEmpty) {
      live = true;
      _loose.forEach((piece, loose) => _float(piece, loose, dt));
    }
    for (final body in [...pieces.values, secondTasks]) {
      if (body._step(now, dt)) live = true;
    }
    if (sparks.isNotEmpty) {
      live = true;
      sparks.removeWhere((spark) => now > spark.start + spark.length);
      sparksChanged.now();
    }
    if (plant._step(now, dt, tilt.value.dx)) live = true;
    if (orbit._step(now, dt)) live = true;
    return live;
  }

  /// The part of the way that is gone after [dt], for something that goes
  /// [part] of it in each frame of 60.
  static double _share(double part, double dt) =>
      1 - math.pow(1 - part, dt * 60).toDouble();

  // The scenes.

  /// Brings everything to where [state] wants it.
  void follow(WelcomeState state) {
    final before = _state;
    _state = state;
    final entered = before.round != state.round;
    if (entered) _enter(state);
    if (entered ||
        before.loose != state.loose ||
        before.chosen != state.chosen ||
        before.onlyChosen != state.onlyChosen) {
      _layOut(entered: entered);
    }
    for (final piece in state.settled.difference(before.settled)) {
      if (!still) pieces[piece]!._landed = 0;
    }
    if (state.hand case WelcomeHand(pulls: true, :final WelcomePiece spot)) {
      _pull(spot);
    } else if (before.hand case WelcomeHand(pulls: true, :final spot)) {
      _loose[spot]
        ?..pull = null
        ..held = false;
      held.value = null;
    }
    if (!before.awakePlant && state.awakePlant && !still) plant.awake = true;
    if (state.scene == WelcomeScene.plant && before.pokes != state.pokes) {
      plant._growTo(0.9 + state.pokes * 0.065, now);
    }
    if (state.leaving && !before.leaving) orbit.foldFrom = now;
    wake();
  }

  /// Everything is where it belongs at once, such as in a window that changes
  /// its size.
  void fit(WelcomePlan plan, {required bool short}) {
    this.plan = plan;
    plant.box = plan.plant(short: short);
    _loose.forEach((piece, loose) => loose.home = plan.loose(piece));
    if (_state.scene == WelcomeScene.end) {
      _fitOrbit();
      orbit._place(now, 0, still: still);
    }
    _layOut(jump: true);
  }

  /// The same places in the other direction.
  void turn(WelcomePlan plan) {
    this.plan = plan;
    _loose.forEach((piece, loose) => loose.home = plan.loose(piece));
    if (_state.scene == WelcomeScene.end) _fitOrbit();
    _layOut();
    wake();
  }

  void _enter(WelcomeState state) {
    _loose.clear();
    held.value = null;
    near.value = false;
    sparks.removeWhere((spark) => spark is WelcomeDot || spark is WelcomeLeaf);
    secondTasks._go(
      WelcomePose(
        Rect.fromLTWH(plan.rtl ? plan.size.width - 10 : 0, 0, 10, 10),
      ),
      now: now,
      opacity: 0,
      jump: true,
    );
    final shows =
        state.scene == WelcomeScene.plant || state.scene == WelcomeScene.end;
    plant
      ..awake = false
      ..rest()
      .._growTo(0.9, now, jump: true)
      ..shown = shows && !state.opening
      ..grows = double.negativeInfinity;
    orbit.on = false;
    if (state.scene == WelcomeScene.plant && state.opening) _dropSeed();
    if (state.scene == WelcomeScene.end) {
      orbit
        ..on = true
        ..angle = 0
        ..speed = 0
        ..holds = false
        ..foldFrom = null
        ..start = now + (still ? 0 : WelcomeTimes.orbit.inMilliseconds);
      _fitOrbit();
      if (!still) plant.grows = now;
      orbit._place(now, 0, still: still);
    }
    plant.changed();
    orbit.changed();
    sparksChanged.now();
  }

  void _fitOrbit() {
    orbit
      ..center = plan.center
      ..radius = plan.orbit
      ..direction = plan.rtl ? -1 : 1;
    final scale = plan.plantInOrbit(plant.box);
    plant
      .._growTo(scale, now, jump: true)
      ..rise = (1 - scale) * 0.42 * plant.box;
  }

  void _layOut({bool jump = false, bool entered = false}) {
    final state = _state;
    final at = jump || still;
    void put(
      WelcomePiece piece,
      WelcomePose to, {
      double opacity = 1,
      int ms = 640,
      int wait = 0,
      Curve curve = NamaaMotion.easeEnter,
    }) => pieces[piece]!._go(
      to,
      now: now,
      opacity: opacity,
      ms: ms,
      wait: wait,
      curve: curve,
      jump: at,
    );
    void hide(WelcomePiece piece, double scale, int ms, Curve curve) =>
        put(piece, plan.hidden(piece, scale), opacity: 0, ms: ms, curve: curve);

    switch (state.scene) {
      case WelcomeScene.plant || WelcomeScene.end:
        for (final piece in WelcomePiece.values) {
          hide(piece, 0.1, 480, NamaaMotion.easeMorph);
        }
      case WelcomeScene.pieces:
        for (final piece in WelcomePiece.values) {
          if (state.loose.contains(piece)) {
            if (!_loose.containsKey(piece)) {
              _loosen(piece, fromMiddle: entered);
            }
          } else {
            _loose.remove(piece);
            if (held.value == piece) held.value = null;
            put(
              piece,
              WelcomePose(plan.inPlace(piece)),
              ms: 560,
              curve: WelcomeCurves.lands,
            );
          }
        }
      case WelcomeScene.choose:
        final chosen = [...WelcomePiece.values.where(state.chosen.contains)];
        final all = !state.onlyChosen || chosen.isEmpty;
        final shares = all ? const <Rect>[] : plan.shares(chosen.length);
        for (final piece in WelcomePiece.values) {
          final share = chosen.indexOf(piece);
          if (all) {
            put(
              piece,
              WelcomePose(plan.inPlace(piece)),
              curve: NamaaMotion.easeMorph,
            );
          } else if (share < 0) {
            put(
              piece,
              WelcomePose(plan.inPlace(piece), scale: 0.7),
              opacity: 0,
              ms: 360,
              curve: NamaaMotion.easeExit,
            );
          } else {
            put(
              piece,
              WelcomePose(shares[share]),
              wait: 160,
              curve: NamaaMotion.easeMorph,
            );
          }
        }
      case WelcomeScene.friends:
        for (final piece in WelcomePiece.values) {
          switch (piece) {
            case WelcomePiece.training:
              put(piece, WelcomePose(plan.race), curve: NamaaMotion.easeMorph);
            case WelcomePiece.tasks:
              put(
                piece,
                WelcomePose(plan.project),
                curve: NamaaMotion.easeMorph,
              );
            default:
              hide(piece, 0.6, 360, NamaaMotion.easeEnter);
          }
        }
      case WelcomeScene.offline:
        for (final piece in WelcomePiece.values) {
          if (piece == WelcomePiece.tasks) {
            put(
              piece,
              WelcomePose(plan.phonePiece),
              curve: NamaaMotion.easeMorph,
            );
          } else {
            hide(piece, 0.6, 360, NamaaMotion.easeEnter);
          }
        }
        secondTasks._go(
          WelcomePose(plan.computerPiece),
          now: now,
          curve: NamaaMotion.easeMorph,
          jump: at,
        );
    }
  }

  // Loose pieces.

  void _loosen(WelcomePiece piece, {required bool fromMiddle}) {
    final body = pieces[piece]!;
    final home = plan.loose(piece);
    final loose = _Loose(piece.index, home, body.pose.rect.size, now);
    if (fromMiddle) {
      // They come out of the middle, where the plant was.
      loose
        ..at = plan.heart - home.rect.center
        ..speed = Offset(
          (_random.nextDouble() - 0.5) * 500,
          -200 - _random.nextDouble() * 300,
        );
    } else {
      loose
        ..at = body.pose.rect.center - home.rect.center
        ..scale = 1
        ..speed = Offset(
          (body.pose.rect.center.dx - plan.center.dx) * 6,
          (_random.nextDouble() - 0.7) * 700,
        );
    }
    _loose[piece] = loose;
    body
      .._to = null
      .._landed = null
      .._show(1, now: now);
  }

  void _float(WelcomePiece piece, _Loose loose, double dt) {
    if (loose.pull case (final from, final to, final since)) {
      final t = ((now - since) / 800).clamp(0.0, 1.0);
      loose.at = Offset.lerp(from, to, Curves.easeInOutQuad.transform(t))!;
    } else if (!loose.held) {
      final n = loose.order, w = now / 1000;
      final depth = 0.5 + n % 3 * 0.35;
      var to = Offset(
        math.sin(w * 0.9 + n * 1.7) * 4 + tilt.value.dx * 34 * depth,
        math.cos(w * 0.7 + n * 2.1) * 5 + tilt.value.dy * 26 * depth,
      );
      if (mouse case final mouse?) {
        final away = loose.home.rect.center + loose.at - mouse;
        const reach = 150.0;
        if (away.distance < reach && away.distance > 0) {
          final push = math.pow(1 - away.distance / reach, 2) * 46;
          to += away / away.distance * push.toDouble();
        }
      }
      loose
        ..speed += ((to - loose.at) * 70 - loose.speed * 10) * dt
        ..at += loose.speed * dt;
    }
    loose.scale += ((loose.held ? 1.06 : 1) - loose.scale) * _share(0.14, dt);
    final size = Size.lerp(
      loose.sizeFrom,
      loose.home.rect.size,
      NamaaMotion.easeEnter.transform(
        ((now - loose.since) / 360).clamp(0.0, 1.0),
      ),
    )!;
    final home = loose.home;
    pieces[piece]!
      ..pose = WelcomePose(
        Rect.fromCenter(
          center: home.rect.center + loose.at,
          width: size.width,
          height: size.height,
        ),
        turn:
            (loose.held ? home.turn * 0.3 : home.turn) +
            (loose.speed.dx * 0.015).clamp(-10, 10),
        scale: loose.scale,
      )
      ..notifyListeners();
  }

  /// The loose piece under [point], the highest first.
  WelcomePiece? looseAt(Offset point) {
    for (final piece in WelcomePiece.values.reversed) {
      if (_loose.containsKey(piece) && _covers(piece, point)) return piece;
    }
    return null;
  }

  bool _covers(WelcomePiece piece, Offset point) {
    final pose = pieces[piece]!.pose;
    final angle = -pose.turn * math.pi / 180;
    final p = point - pose.rect.center;
    final x = p.dx * math.cos(angle) - p.dy * math.sin(angle);
    final y = p.dx * math.sin(angle) + p.dy * math.cos(angle);
    return x.abs() < pose.rect.width * pose.scale / 2 &&
        y.abs() < pose.rect.height * pose.scale / 2;
  }

  void hold(WelcomePiece piece) {
    _loose[piece]?.held = true;
    held.value = piece;
    near.value = false;
  }

  /// Moves the held piece by [by] in [seconds].
  void drag(WelcomePiece piece, Offset by, double seconds) {
    final loose = _loose[piece];
    if (loose == null) return;
    loose
      ..at += by
      ..speed = by / math.max(0.008, seconds) * 0.5 + loose.speed * 0.5;
    final place = plan.inPlace(piece);
    final away = (loose.home.rect.center + loose.at - place.center).distance;
    near.value = away < math.max(84, place.width * 0.42);
  }

  /// Lets go of the piece. It floats back with the speed of the hand.
  void release(WelcomePiece piece) {
    final loose = _loose[piece];
    held.value = null;
    near.value = false;
    if (loose == null) return;
    const most = 1800.0;
    loose
      ..held = false
      ..speed = Offset(
        loose.speed.dx.clamp(-most, most),
        loose.speed.dy.clamp(-most, most),
      );
  }

  void _pull(WelcomePiece piece) {
    final loose = _loose[piece];
    if (loose == null || loose.pull != null) return;
    hold(piece);
    loose.pull = (
      loose.at,
      plan.inPlace(piece).center - loose.home.rect.center,
      now,
    );
  }

  /// A wave that starts from the corner, over the pieces in place.
  void wave() {
    if (still) return;
    for (final MapEntry(key: piece, value: body) in pieces.entries) {
      final at = plan.design(piece);
      body._landed = -(at.left + at.top) * 0.55 / 360;
    }
    wake();
  }

  // The plant, and what is drawn over the stage.

  void _add(WelcomeSpark spark) {
    if (still) return;
    sparks.add(spark);
    wake();
  }

  Offset get _ground =>
      plan.center + Offset(-plant.box * 0.036, plant.box * 0.40);

  void _dropSeed() => _add(
    WelcomeSeed(
      now + WelcomeTimes.seed.inMilliseconds,
      _ground,
      plan.size.height,
    ),
  );

  /// The seed is in the ground: the plant grows out of it.
  void sow() {
    _add(WelcomeRing(now, 1300, _ground, 3.4));
    plant
      ..shown = true
      ..grows = now
      ..changed();
    wake();
  }

  void ring(double grows, {double ms = 900}) =>
      _add(WelcomeRing(now, ms, plan.center, grows));

  void poke(int direction, int pokes) {
    if (still) return;
    plant.sway.push(direction * 110, direction * 240, direction * -280);
    if (_state.scene == WelcomeScene.end) orbit.speed += orbit.direction * 1.5;
    ring(2.2 + pokes * 0.4);
  }

  /// The services are inside the plant, which takes them in.
  void swell() {
    if (still) return;
    ring(3);
    plant
      ..sway.push(160, 0, -300)
      .._growTo(plant.scale * 1.12, now);
    wake();
  }

  /// The plant as it is now, for the page it goes on to. [stage] is where the
  /// stage is in the window.
  NamaaPlantOnItsWay plantOnItsWay(Offset stage) {
    final ring = sparks.whereType<WelcomeRing>().lastOrNull;
    return NamaaPlantOnItsWay(
      box: Rect.fromCircle(
        center: stage + plan.center - Offset(0, plant.rise),
        radius: plant.box / 2,
      ),
      scale: plant.scale,
      sway: NamaaPlantSway.from(plant.sway),
      ringAt: stage + plan.center,
      ringSince: ring == null ? 900 : now - ring.start,
    );
  }

  void leaves(Offset from) {
    if (still) return;
    for (var i = 0; i < 22; i++) {
      final angle = -(_random.nextDouble() * 150 + 15) * math.pi / 180;
      final far = 70 + _random.nextDouble() * 150;
      final side = _random.nextBool() ? 1 : -1;
      _add(
        WelcomeLeaf(
          now,
          1100 + _random.nextDouble() * 500,
          from,
          Offset(
            math.cos(angle) * far * side,
            -math.sin(angle).abs() * far - 30,
          ),
          _random.nextDouble() * 540,
          i % 3,
        ),
      );
    }
  }

  void send(Offset from, Offset to) => _add(WelcomeDot(now, from, to));

  /// The phone was turned, from -1 to 1 on each side.
  void tiltTo(Offset to) {
    if (still) return;
    _tiltTo = Offset(to.dx.clamp(-1, 1), to.dy.clamp(-1, 1));
    if ((_tiltTo - tilt.value).distance > 0.01) wake();
  }
}

/// Says that something changed, without saying what.
class WelcomeChanges extends ChangeNotifier {
  void now() => notifyListeners();
}

/// The living plant: it leans to the finger, and its leaves follow later.
class WelcomePlantMotion extends WelcomeChanges {
  double box = 200;
  bool shown = false;

  /// When it started to grow. Long ago means that it is grown.
  double grows = double.negativeInfinity;

  /// The share of its growth.
  final ValueNotifier<double> grown = ValueNotifier(1);

  final NamaaPlantSway sway = NamaaPlantSway();
  final ValueNotifier<NamaaPlantPose> pose = ValueNotifier(
    const NamaaPlantPose(),
  );

  bool _awake = false;

  /// It answers to the finger. Until then it only grows.
  bool get awake => _awake;
  set awake(bool to) {
    if (_awake == to) return;
    _awake = to;
    changed();
  }

  /// Where the finger or the mouse is, in degrees.
  double wants = 0;

  double scale = 0.9;
  double _scaleFrom = 0.9, _scaleTo = 0.9, _scaleStart = 0;

  /// It stands higher when it is small, so it stays in the middle.
  double rise = 0;

  void changed() => now();

  void rest() {
    sway.rest();
    wants = rise = 0;
    pose.value = const NamaaPlantPose();
  }

  void _growTo(double to, double now, {bool jump = false}) {
    _scaleFrom = jump ? to : scale;
    _scaleTo = to;
    _scaleStart = now;
    if (jump) scale = to;
  }

  bool _step(double now, double dt, double tilt) {
    var live = false;
    final growth = ((now - grows) / IdentityMotion.cycle.inMilliseconds).clamp(
      0.0,
      1.0,
    );
    if (grown.value != growth) {
      grown.value = growth;
      live = growth < 1;
    }
    if (scale != _scaleTo) {
      final t = ((now - _scaleStart) / 480).clamp(0.0, 1.0);
      scale =
          _scaleFrom +
          (_scaleTo - _scaleFrom) * NamaaMotion.easeEnter.transform(t);
      live = true;
      changed();
    }
    if (awake) {
      live = true;
      sway.live(now / 1000, dt, wants: wants + tilt * 14);
      // Only the drawing follows it, and nothing is built again.
      pose.value = sway.pose;
    }
    return live;
  }

  @override
  void dispose() {
    grown.dispose();
    pose.dispose();
    super.dispose();
  }
}

/// Where a service of the end is, how large, and how much it shows.
typedef WelcomeServicePose = ({Offset at, double scale, double opacity});

/// The eight services going round the plant.
class WelcomeOrbit extends WelcomeChanges {
  static const double cruise = 0.13;

  bool on = false;
  double angle = 0;
  double speed = 0;
  double start = 0;
  double? foldFrom;
  int direction = 1;
  Offset center = Offset.zero;

  /// Half the width and half the height of the path.
  Size radius = Size.zero;

  /// The hand has it.
  bool holds = false;

  List<WelcomeServicePose> services = const [];

  void changed() => now();

  /// Turns with the hand, by [by] radians in [seconds].
  void spin(double by, double seconds) {
    angle += by;
    speed = (by / math.max(0.008, seconds) * 0.5 + speed * 0.5).clamp(-7, 7);
  }

  bool _step(double now, double dt) {
    if (!on) return false;
    speed += (cruise * direction - speed) * math.min(1, dt * 1.1);
    if (!holds) angle += speed * dt;
    _place(now, dt);
    changed();
    return true;
  }

  void _place(double now, double dt, {bool still = false}) {
    final count = WelcomePiece.values.length;
    final between = WelcomeTimes.betweenServices.inMilliseconds;
    services = [
      for (var i = 0; i < count; i++)
        () {
          final out = (now - start - i * between) / 1300;
          var k = still
              ? 1.0
              : Curves.easeOutExpo.transform(out.clamp(0.0, 1.0));
          if (foldFrom case final from?) {
            final t = ((now - from - i * 28) / 460).clamp(0.0, 1.0);
            k *= 1 - t * t * t;
          }
          final turn =
              -math.pi / 2 +
              direction * i * math.pi * 2 / count +
              angle -
              direction * (1 - k) * 1.5;
          return (
            at:
                center +
                Offset(
                  math.cos(turn) * radius.width * k,
                  math.sin(turn) * radius.height * k,
                ),
            scale: 0.2 + 0.8 * k,
            opacity: math.min(1.0, k * 2.4),
          );
        }(),
    ];
  }
}
