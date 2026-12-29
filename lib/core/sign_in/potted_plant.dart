import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/identity_tokens.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
import 'package:namaa/app/widgets/namaa_loader.dart';
import 'package:namaa/app/widgets/namaa_plant.dart';
import 'package:namaa/core/welcome/stage/welcome_look.dart';

/// The way from Welcome to its pot, in milliseconds since the page opened.
abstract final class PlantArrival {
  /// The plant takes itself in until it is a seed.
  static const double shrinks = 980;

  /// The seed hops, and comes down in the pot.
  static const double hops = 980;
  static const double hopLasts = 880;
  static const double lands = hops + hopLasts;

  /// The pot comes up from under the page.
  static const double pot = 1070;
  static const double potLasts = 760;

  /// The words of the page start.
  static const double words = 1400;

  /// The plant grows out of the pot.
  static const double grows = 1990;

  static const double squash = 460;
}

/// The way of the drop that the boxes of the code became, in milliseconds
/// since it left.
abstract final class PlantDrop {
  static const double lasts = 820;
  static const double lands = 740;

  static const Curve ease = Cubic(0.45, 0, 0.55, 1);

  /// The share of its way after which it only flattens into the pot.
  static const double flattens = 0.9;
}

/// A drop of what is being saved, in milliseconds since it showed. It waits a
/// little above the pot, then falls.
abstract final class PlantPour {
  static const double waits = 213;
  static const double lands = 500;
  static const double lasts = 560;

  /// How high it shows and waits over where it lands, and to which side.
  static const double shows = 94;
  static const double hangs = 84;
  static const double aside = 5;
}

/// What a page does to its plant.
class PottedPlantController {
  PottedPlantMotion? _motion;

  /// A push of strength [k], to one side or the other with [direction].
  void push(double k, double direction) => _motion?.push(k, direction);

  /// The push and the ring of a plant that has become whole.
  void bloom() => _motion?.bloom();

  /// Something was written that is not to be seen.
  void stir() => _motion?.stir();

  /// How far it leans to what draws it, in degrees.
  set wants(double degrees) => _motion?.wants = degrees;

  /// A digit was written: a small lean, to one side and then to the other.
  void nudge() => _motion?.nudge();

  /// The loader is running in the pot.
  bool get loading => _motion?.loaderAt != null;

  /// The middle of the plant in the window.
  Offset? get middle => _place?.call().center;

  /// The square of the pot and the plant in the window.
  Rect? get place => _place?.call();

  /// Hands the plant over, to be drawn somewhere else.
  PottedPlantMotion? lend() => _motion?..lent = true;

  /// Lets a drop fly from [inWindow] into the pot.
  void drop(Offset inWindow) => _motion?.drop(_toPage!(inWindow));

  Offset Function(Offset inWindow)? _toPage;
  Rect Function()? _place;
}

/// The plant of the pages that lead into the app: it stands in a pot, and
/// lives. With [from] it first comes from Welcome, as a seed.
///
/// It covers the page, and takes no touches.
class PottedPlant extends StatefulWidget {
  const PottedPlant({
    super.key,
    required this.box,
    required this.growth,
    this.sleep = 0,
    this.thirst = 0,
    this.rings = true,
    this.loading = false,
    this.stopped = false,
    this.end,
    this.from,
    this.controller,
    this.motion,
    this.follow,
    this.glass = 0,
  });

  /// A plant that lived somewhere else, and goes on here.
  final PottedPlantMotion? motion;

  /// The square while it travels, asked at every painting, in place of [box].
  final Rect Function()? follow;

  /// How much the pot wears its colors for glass, from 0 to 1.
  final double glass;

  /// The square of the pot and the plant, in the page.
  final Rect box;

  /// How much of the plant is out, up to 1.
  final double growth;

  /// How deep it sleeps, from 0 to 1.
  final double sleep;

  /// How thirsty it is, from 0 to 1.
  final double thirst;

  /// It is celebrated when it grows whole.
  final bool rings;

  /// The loader grows in the pot in place of the plant.
  final bool loading;

  /// What it was waiting for stopped: the plant is back, with a push.
  final bool stopped;

  /// Where [box] ends, while the pot is on its way there.
  final Rect? end;
  final NamaaPlantOnItsWay? from;
  final PottedPlantController? controller;

  @override
  State<PottedPlant> createState() => _PottedPlantState();
}

class _PottedPlantState extends State<PottedPlant>
    with SingleTickerProviderStateMixin {
  late final PottedPlantMotion _motion =
      widget.motion ?? PottedPlantMotion(from: widget.from, onTouch: () {});
  late final Ticker _ticker = createTicker(_onTick);
  Duration _last = Duration.zero;

  void _onTick(Duration elapsed) {
    _motion.step((elapsed - _last).inMicroseconds / 1e6);
    _last = elapsed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow();
  }

  @override
  void initState() {
    super.initState();
    _motion.onTouch = () => NamaaHaptics.light(context);
    _attach();
  }

  void _attach() => widget.controller
    ?.._motion = _motion
    .._toPage = ((inWindow) => _page.globalToLocal(inWindow))
    .._place = (() =>
        _page.localToGlobal(widget.box.topLeft) & widget.box.size);

  RenderBox get _page => context.findRenderObject()! as RenderBox;

  @override
  void didUpdateWidget(PottedPlant old) {
    super.didUpdateWidget(old);
    _attach();
    _follow();
  }

  void _follow() {
    final still = MediaQuery.disableAnimationsOf(context);
    _motion
      ..still = still
      ..rings = widget.rings
      ..sleep = widget.sleep
      ..thirst = widget.thirst
      // Both before the growth: the one looks at the loader before it goes, and
      // the other at whether this is the first look.
      ..stopped = widget.stopped
      ..loads = widget.loading
      ..growth = widget.growth;
    if (still) {
      _ticker.stop();
      _motion.stand();
    } else if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    if (widget.controller?._motion == _motion) {
      widget.controller
        ?.._motion = null
        .._toPage = null
        .._place = null;
    }
    // One that was lent lives on.
    if (widget.motion == null && !_motion.lent) _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: PottedPlantPainter(
            _motion,
            box: widget.box,
            end: widget.end ?? widget.box,
            follow: widget.follow,
            colors: NamaaColors.of(context),
            pot: PotColors.of(context),
            glass: widget.glass,
          ),
          size: Size.infinite,
        ),
      ),
    ),
  );
}

/// How the plant in the pot moves, and how it came there.
class PottedPlantMotion extends ChangeNotifier {
  PottedPlantMotion({this.from, required this.onTouch})
    : _coming = from == null ? null : NamaaPlantSway.from(from.sway),
      now = from == null ? PlantArrival.grows : 0;

  final NamaaPlantOnItsWay? from;

  /// The seed is ready to hop, and it or a drop is in the pot.
  VoidCallback onTouch;

  /// Handed over by the page that made it, which does not end it then.
  bool lent = false;

  /// The sway of the plant that is on its way.
  final NamaaPlantSway? _coming;
  final NamaaPlantSway _sway = NamaaPlantSway();

  /// Milliseconds since the page opened.
  double now;

  /// How much of the plant is wanted out, and how much is.
  double get growth => _growth;
  double _growth = 0;
  bool _told = false;
  double _grown = 0, _speed = 0;

  set growth(double value) {
    // It has just become whole.
    if (_told && rings && _growth < _whole && value >= _whole) bloom();
    _told = true;
    _growth = value;
  }

  static const double _whole = 0.999;

  /// It is celebrated when it grows whole.
  bool rings = true;

  /// How deep it is wanted asleep, and how deep it is.
  double? _sleepWanted;
  double _sleep = 0, _sleepSpeed = 0;

  set sleep(double value) {
    // One that begins asleep does not fall asleep.
    if (_sleepWanted == null) _sleep = value;
    _sleepWanted = value;
  }

  /// How thirsty it is wanted, and how thirsty it is. A drop that is on its
  /// way keeps it as it was until it lands.
  double _thirstWanted = 0, _thirstHeld = 0;
  double _thirst = 0, _thirstSpeed = 0;

  set thirst(double value) => _thirstWanted = value;

  bool get _dropFlies => _dropFrom != null && now < _dropAt + PlantDrop.lands;

  /// When the loader began, or will.
  double? _loadFrom;

  /// The sway comes to rest this long before the loader takes over.
  static final double _rests = NamaaMotion.fastExit.inMilliseconds.toDouble();

  set loads(bool value) {
    if (value == (_loadFrom != null)) return;
    // One that begins loading does not rest first.
    _loadFrom = !value
        ? null
        : !_told || still
        ? now
        : now + _rests;
  }

  /// For how many milliseconds the loader has run, or null without it.
  double? get loaderAt {
    final from = _loadFrom;
    if (from == null) return null;
    if (still) return 0;
    return now < from ? null : now - from;
  }

  bool _stopped = false;
  bool get stopped => _stopped;

  set stopped(bool value) {
    if (value == _stopped) return;
    _stopped = value;
    if (!value) return;
    if (loaderAt != null) {
      _grown = 1;
      _speed = 0;
      _sway.rest();
    }
    _loadFrom = null;
    push(1, 1);
  }

  void bloom() {
    if (still) return;
    push(0.8, 1);
    _ringFrom = now + 260;
  }

  /// The user asked for less motion.
  bool still = false;

  /// How far it leans to what draws it, in degrees.
  double wants = 0;
  double? _ringFrom;
  final _random = math.Random();

  /// The share of the ring at its root that has passed, or null without one.
  double? get ring => _ringFrom == null ? null : (now - _ringFrom!) / 1100;

  void push(double k, double direction) {
    if (still) return;
    final by = k * direction;
    _sway.push(90 * by, 200 * by, -240 * by);
  }

  void stir() {
    if (still) return;
    _sway.push(_random.nextBool() ? 9 : -9, 0, 30);
  }

  double _side = -1;

  void nudge() {
    if (still) return;
    _side = -_side;
    _sway.push(14 * _side, 0, 0);
  }

  /// Where the drop left from, in the page.
  Offset? get dropFrom => _dropFrom;
  Offset? _dropFrom;
  double _dropAt = 0;

  void drop(Offset from) {
    if (still) return;
    _dropFrom = from;
    _dropAt = now;
    _thirstHeld = _thirstWanted;
  }

  /// The share of the way of the drop, or null without one.
  double? get dropped {
    if (_dropFrom == null) return null;
    final t = (now - _dropAt) / PlantDrop.lasts;
    return t >= 1 ? null : t;
  }

  double? _pouredAt;

  /// Lets a drop of what is being saved fall into the pot.
  void pour() {
    if (!still) _pouredAt = now;
  }

  /// For how many milliseconds the drop has been there, or null without one.
  double? get poured {
    final at = _pouredAt;
    if (at == null || now - at >= PlantPour.lasts) return null;
    return now - at;
  }

  /// The plant that is on its way is still a plant.
  bool get shrinking => from != null && now < PlantArrival.shrinks;

  /// The share of the hop of the seed, or null when it does not hop.
  double? get hop {
    if (from == null) return null;
    final t = (now - PlantArrival.hops) / PlantArrival.hopLasts;
    return t < 0 || t >= 1 ? null : t;
  }

  /// How far the pot still is under its place, from 1 to 0.
  double get potBelow =>
      1 -
      NamaaMotion.easeEnter.transform(
        ((now - PlantArrival.pot) / PlantArrival.potLasts).clamp(0.0, 1.0),
      );

  /// The size of the pot while the seed or a drop presses it down.
  Size get squash {
    final poured = _pouredAt == null ? null : _pouredAt! + PlantPour.lands;
    final landed = poured != null && now >= poured
        ? poured
        : _dropFrom != null && now >= _dropAt + PlantDrop.lands
        ? _dropAt + PlantDrop.lands
        : from == null
        ? null
        : PlantArrival.lands;
    final t = landed == null
        ? 1.0
        : ((now - landed) / PlantArrival.squash).clamp(0.0, 1.0);
    const sizes = [
      (0.0, Size(1, 1)),
      (0.25, Size(1.035, 0.94)),
      (0.55, Size(0.985, 1.025)),
      (1.0, Size(1, 1)),
    ];
    final u = Curves.easeOut.transform(t);
    for (var i = 1; i < sizes.length; i++) {
      final (start, before) = sizes[i - 1];
      final (end, after) = sizes[i];
      if (u <= end) {
        return Size.lerp(before, after, (u - start) / (end - start))!;
      }
    }
    return sizes.last.$2;
  }

  void step(double seconds) {
    final before = now;
    now += seconds * 1000;
    // A stop of the device must not throw the leaves away.
    final dt = math.min(0.032, seconds);
    bool passes(double time) => before < time && now >= time;
    if (shrinking) _coming!.settle(dt);
    if (now >= PlantArrival.grows) {
      _sway.live(now / 1000, dt, wants: wants);
      _speed += ((growth - _grown) * 70 - _speed * 11) * dt;
      _grown += _speed * dt;
      _sleepSpeed +=
          (((_sleepWanted ?? 0) - _sleep) * 46 - _sleepSpeed * 12) * dt;
      _sleep += _sleepSpeed * dt;
      final thirst = _dropFlies ? _thirstHeld : _thirstWanted;
      _thirstSpeed += ((thirst - _thirst) * 34 - _thirstSpeed * 9) * dt;
      _thirst += _thirstSpeed * dt;
    }
    notifyListeners();
    if (from != null &&
        (passes(PlantArrival.hops) || passes(PlantArrival.lands))) {
      onTouch();
    }
    if (_dropFrom != null && passes(_dropAt + PlantDrop.lands)) {
      onTouch();
      push(1, 1);
    }
    if (_pouredAt != null && passes(_pouredAt! + PlantPour.lands)) {
      onTouch();
      push(0.35, 1);
    }
  }

  /// Everything is in its place, and still.
  void stand() {
    now = math.max(now, PlantArrival.lands + PlantArrival.squash);
    _sway.rest();
    _ringFrom = null;
    _speed = 0;
    _grown = growth;
    _sleepSpeed = 0;
    _sleep = _sleepWanted ?? 0;
    _thirstSpeed = 0;
    _thirst = _thirstWanted;
    notifyListeners();
  }

  /// The plant that takes itself in: the small leaf goes first, then the stem,
  /// and the big leaf closes into the seed.
  NamaaPlantPose get shrunk {
    const smooth = NamaaPlant.smooth;
    final u = ((now - 60) / (PlantArrival.shrinks - 60)).clamp(0.0, 1.0);
    final left = 1 - u;
    final opens = 9 * math.sin(math.pi * math.min(1, u / 0.24));
    final sway = _coming!.pose;
    return NamaaPlantPose(
      lean: sway.lean * left,
      small: sway.small * left - opens + 22 * smooth(0.2, 0.5, u),
      big: sway.big * left + opens - 34 * smooth(0.2, 0.66, u),
      seed: smooth(0.12, 1, u),
    );
  }

  /// The size of the seed that lies in the pot until the plant is out of it.
  double get seed =>
      now < PlantArrival.lands ? 0 : 1 - NamaaPlant.smooth(0.02, 0.14, _grown);

  double get _out => NamaaPlant.smooth(0, 0.22, math.max(0, _grown));

  /// The size of the plant in the pot, from its foot.
  double get size => _out * (0.27 + 0.73 * _grown.clamp(0.0, 1.04));

  NamaaPlantPose get pose {
    final young = 1 - _grown.clamp(0.0, 1.0);
    final hidden = 1 - _out;
    final sway = _sway.pose;
    // Asleep it hangs and moves less, and only breathes.
    final awake = 1 - 0.75 * _sleep;
    final breath = still ? 0 : math.sin(now / 1000 * 1.7) * 2.2 * _sleep;
    // Still before the loader takes its place, so no cut is seen.
    final moves = _loadFrom == null
        ? awake
        : awake * ((_loadFrom! - now) / _rests).clamp(0.0, 1.0);
    return NamaaPlantPose(
      lean: sway.lean * moves + _thirst * 5 + _sleep * 12,
      small:
          sway.small * moves +
          young * 16 +
          hidden * 26 -
          _thirst * 30 +
          _sleep * 62 +
          breath,
      big:
          sway.big * moves -
          young * 12 -
          hidden * 14 +
          _thirst * 40 -
          _sleep * 36 -
          breath,
    );
  }
}

class PottedPlantPainter extends CustomPainter {
  PottedPlantPainter(
    this.motion, {
    required this._box,
    required this.end,
    required this.colors,
    required this.pot,
    this.follow,
    this.glass = 0,
  }) : super(repaint: motion);

  final PottedPlantMotion motion;
  final Rect _box;
  final Rect Function()? follow;
  final Rect end;
  final NamaaColors colors;
  final PotColors pot;
  final double glass;

  /// The square of the pot and the plant now.
  Rect get box => follow?.call() ?? _box;

  /// Where the stem goes into the pot, and the size of the plant there.
  static const Offset _root = Offset(0.5, 0.753);
  static const double _plant = 0.8;

  /// The base of the stem in the square of the plant.
  static const Offset _stem = Offset(0.464, 0.92);

  /// Where the seed falls to, and how wide it is there.
  static const Offset _bed = Offset(0.5, 0.75);
  static const double _seedWidth = 0.09;

  /// Where it lies after that, with its tip over the rim, and the place in it
  /// that it gets smaller around.
  static const Offset _lies = Offset(0.5, 0.675);
  static const double _liesWidth = 0.088;
  static const Offset _seedFoot = Offset(104, 107.8);

  Offset _inBox(Offset share) =>
      box.topLeft + Offset(share.dx * box.width, share.dy * box.height);

  @override
  void paint(Canvas canvas, Size size) {
    if (box.isEmpty) return;
    final ink = NamaaPlantInk.of(colors);
    if (motion.from case final from?) {
      paintNamaaRing(
        canvas,
        from.ringAt,
        t: (motion.now + from.ringSince) / 900,
        grows: 3,
        color: colors.text,
      );
      if (motion.shrinking) _onItsWay(canvas, from, ink);
      if (motion.hop case final t?) _seed(canvas, from, t, ink);
    }
    if (motion.ring case final t?) {
      paintNamaaRing(
        canvas,
        _inBox(const Offset(0.5, 0.69)) - const Offset(0, 24),
        t: t,
        grows: 3.6,
        color: colors.text,
      );
    }
    if ((motion.dropFrom, motion.dropped) case (final from?, final t?)) {
      _drop(canvas, from, t);
    }
    // Behind the plant.
    if (motion.poured case final ms?) _pour(canvas, ms);
    canvas
      ..save()
      ..translate(0, (size.height - box.top + 20) * motion.potBelow);
    if (motion.loaderAt case final ms?) {
      _loader(canvas, ms, ink);
    } else if (motion.size > 0) {
      final root = _inBox(_root);
      canvas
        ..save()
        ..translate(root.dx, root.dy)
        ..scale(_plant * motion.size * box.width / NamaaPlant.side)
        ..translate(-_stem.dx * NamaaPlant.side, -_stem.dy * NamaaPlant.side);
      NamaaPlant.paint(canvas, motion.pose, ink);
      canvas.restore();
    }
    if (motion.seed > 0) {
      final middle = _inBox(_lies);
      final unit = _liesWidth * box.width / NamaaPlant.seedWidth;
      final foot = middle + (_seedFoot - NamaaPlant.seedMiddle) * unit;
      canvas
        ..save()
        ..translate(foot.dx, foot.dy)
        ..scale(unit * motion.seed)
        ..translate(-_seedFoot.dx, -_seedFoot.dy);
      NamaaPlant.paintShape(canvas, NamaaPlantPose.asSeed, ink);
      canvas.restore();
    }
    _pot(canvas);
    canvas.restore();
  }

  /// The mark of the loader, where the whole plant stands.
  void _loader(Canvas canvas, double ms, NamaaPlantInk ink) {
    final side = _plant * box.width;
    final corner = _inBox(_root) - _stem * side;
    canvas
      ..save()
      ..translate(corner.dx, corner.dy);
    NamaaMarkPainter(
      animation: AlwaysStoppedAnimation(
        (ms + IdentityMotion.whole.inMilliseconds) /
            IdentityMotion.cycle.inMilliseconds %
            1,
      ),
      still: motion.still,
      fades: true,
      upper: ink.light,
      lower: ink.dark,
    ).paint(canvas, Size.square(side));
    canvas.restore();
  }

  /// Along an arc over both ends, into the root of the plant.
  void _drop(Canvas canvas, Offset from, double t) {
    final end =
        this.end.topLeft + Offset(0.5 * this.end.width, 0.69 * this.end.height);
    final top = Offset((from.dx + end.dx) / 2, math.min(from.dy, end.dy) - 90);
    final way = PlantDrop.ease.transform(t);
    final u = math.min(1.0, way / PlantDrop.flattens);
    final place =
        from * ((1 - u) * (1 - u)) + top * (2 * u * (1 - u)) + end * (u * u);
    final flat = ((way - PlantDrop.flattens) / (1 - PlantDrop.flattens)).clamp(
      0.0,
      1.0,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: place,
        width: 14 * (1 + 0.6 * flat),
        height: 18 * (1 - 0.7 * flat),
      ),
      Paint()..color = colors.text.withValues(alpha: 1 - flat),
    );
  }

  /// Straight down onto the root of the plant.
  void _pour(Canvas canvas, double ms) {
    final root = _inBox(const Offset(0.5, 0.69));
    const hangs = Offset(-PlantPour.aside, -PlantPour.hangs);
    var place = hangs;
    var size = const Size(1, 1);
    var seen = 1.0;
    if (ms < PlantPour.waits) {
      final t = ms / PlantPour.waits;
      place = Offset.lerp(
        const Offset(-PlantPour.aside, -PlantPour.shows),
        hangs,
        t,
      )!;
      size = Size.square(0.4 + 0.6 * t);
      seen = t;
    } else if (ms < PlantPour.lands) {
      final t = (ms - PlantPour.waits) / (PlantPour.lands - PlantPour.waits);
      place = Offset.lerp(
        hangs,
        Offset.zero,
        WelcomeCurves.falls.transform(t),
      )!;
    } else {
      final t = (ms - PlantPour.lands) / (PlantPour.lasts - PlantPour.lands);
      place = Offset.zero;
      size = Size(1 + 0.6 * t, 1 - 0.7 * t);
      seen = 1 - t;
    }
    canvas.drawOval(
      Rect.fromCenter(
        center: root + place,
        width: 14 * size.width,
        height: 18 * size.height,
      ),
      Paint()..color = colors.text.withValues(alpha: seen.clamp(0.0, 1.0)),
    );
  }

  void _onItsWay(Canvas canvas, NamaaPlantOnItsWay from, NamaaPlantInk ink) {
    final corner = from.inWindow(Offset.zero);
    final unit = (from.inWindow(const Offset(1, 0)) - corner).dx;
    canvas
      ..save()
      ..translate(corner.dx, corner.dy)
      ..scale(unit);
    NamaaPlant.paintShape(canvas, motion.shrunk, ink);
    canvas.restore();
  }

  void _seed(
    Canvas canvas,
    NamaaPlantOnItsWay from,
    double t,
    NamaaPlantInk ink,
  ) {
    final start = from.inWindow(NamaaPlant.seedMiddle);
    final width = NamaaPlant.seedWidthOf(from.box.width) * from.scale;
    final end = _inBox(_bed);
    final small = box.width * _seedWidth / width;
    // Above its own place or the pot, whichever is higher.
    final top =
        math.min(start.dy, _inBox(const Offset(0, 0.69)).dy) -
        box.height * 0.34;
    final steps = [
      _Hop(0, start, curve: const Cubic(0.3, 0, 0.6, 1)),
      _Hop(
        0.13,
        start + const Offset(0, 7),
        flat: const Size(1.14, 0.86),
        curve: const Cubic(0.2, 0.6, 0.35, 1),
      ),
      _Hop(
        0.56,
        Offset(start.dx + (end.dx - start.dx) * 0.6, top),
        scale: (1 + small) / 2,
        turn: -16,
        curve: const Cubic(0.55, 0, 0.85, 0.45),
      ),
      _Hop(1, end, scale: small),
    ];
    final next = steps.indexWhere((step) => step.at > t);
    final a = steps[next - 1], b = steps[next];
    final u = a.curve.transform((t - a.at) / (b.at - a.at));
    final place = Offset.lerp(a.place, b.place, u)!;
    final flat = Size.lerp(a.flat, b.flat, u)!;
    canvas
      ..save()
      ..translate(place.dx, place.dy)
      ..scale(a.scale + (b.scale - a.scale) * u)
      ..rotate((a.turn + (b.turn - a.turn) * u) * math.pi / 180)
      ..scale(flat.width, flat.height)
      ..scale(width / NamaaPlant.seedWidth)
      ..translate(-NamaaPlant.seedMiddle.dx, -NamaaPlant.seedMiddle.dy);
    NamaaPlant.paintShape(canvas, NamaaPlantPose.asSeed, ink);
    canvas.restore();
  }

  static final Path _body = Path()
    ..moveTo(71, 153)
    ..relativeLineTo(58, 0)
    ..relativeLineTo(-5, 34.7)
    ..relativeArcToPoint(
      const Offset(-9.9, 8.3),
      radius: const Radius.circular(10),
    )
    ..lineTo(85.9, 196)
    ..relativeArcToPoint(
      const Offset(-9.9, -8.3),
      radius: const Radius.circular(10),
    )
    ..close();
  static final Path _bodySide = Path()
    ..moveTo(100.7, 153)
    ..lineTo(129, 153)
    ..relativeLineTo(-5, 34.7)
    ..relativeArcToPoint(
      const Offset(-9.9, 8.3),
      radius: const Radius.circular(10),
    )
    ..lineTo(95.4, 196)
    ..close();
  static final Path _shadow = Path()
    ..moveTo(71, 153)
    ..relativeLineTo(58, 0)
    ..relativeLineTo(-0.65, 4.5)
    ..lineTo(71.65, 157.5)
    ..close();
  static final RRect _rim = RRect.fromLTRBR(
    64,
    139,
    136,
    154,
    const Radius.circular(5.5),
  );
  static final Path _rimSide = Path()
    ..moveTo(102.4, 139)
    ..relativeLineTo(28.1, 0)
    ..relativeArcToPoint(
      const Offset(5.5, 5.5),
      radius: const Radius.circular(5.5),
    )
    ..relativeLineTo(0, 4)
    ..relativeArcToPoint(
      const Offset(-5.5, 5.5),
      radius: const Radius.circular(5.5),
    )
    ..relativeLineTo(-29.9, 0)
    ..close();

  void _pot(Canvas canvas) {
    final squash = motion.squash;
    final foot = _inBox(const Offset(0.5, 0.98));
    final face = Paint()
      ..color = Color.lerp(pot.face, pot.onGlass.face, glass)!;
    final side = Paint()
      ..color = Color.lerp(pot.side, pot.onGlass.side, glass)!;
    canvas
      ..save()
      ..translate(foot.dx, foot.dy)
      ..scale(squash.width, squash.height)
      ..translate(box.left - foot.dx, box.top - foot.dy)
      ..scale(box.width / 200)
      ..drawPath(_body, face)
      ..drawPath(_bodySide, side)
      ..drawPath(_shadow, Paint()..color = Color.fromRGBO(0, 0, 0, pot.shade))
      ..drawRRect(_rim, face)
      ..drawPath(_rimSide, side)
      ..restore();
  }

  @override
  bool shouldRepaint(PottedPlantPainter old) =>
      old.motion != motion ||
      follow != null ||
      old._box != _box ||
      old.glass != glass ||
      old.end != end ||
      old.colors != colors ||
      old.pot != pot;
}

/// The seed at one moment of its hop, and how it goes on from there.
class _Hop {
  const _Hop(
    this.at,
    this.place, {
    this.scale = 1,
    this.turn = 0,
    this.flat = const Size(1, 1),
    this.curve = Curves.linear,
  });

  final double at;
  final Offset place;
  final double scale;
  final double turn;
  final Size flat;
  final Curve curve;
}
