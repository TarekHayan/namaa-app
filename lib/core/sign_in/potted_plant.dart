import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/identity_tokens.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
import 'package:namaa/app/widgets/namaa_plant.dart';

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

/// The plant of the pages that lead into the app: it stands in a pot, and
/// lives. With [from] it first comes from Welcome, as a seed.
///
/// It covers the page, and takes no touches.
class PottedPlant extends StatefulWidget {
  const PottedPlant({
    super.key,
    required this.box,
    required this.growth,
    this.from,
  });

  /// The square of the pot and the plant, in the page.
  final Rect box;

  /// How much of the plant is out, up to 1.
  final double growth;
  final NamaaPlantOnItsWay? from;

  @override
  State<PottedPlant> createState() => _PottedPlantState();
}

class _PottedPlantState extends State<PottedPlant>
    with SingleTickerProviderStateMixin {
  late final PottedPlantMotion _motion = PottedPlantMotion(
    from: widget.from,
    onTouch: () => NamaaHaptics.light(context),
  );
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
  void didUpdateWidget(PottedPlant old) {
    super.didUpdateWidget(old);
    _follow();
  }

  void _follow() {
    _motion.growth = widget.growth;
    if (MediaQuery.disableAnimationsOf(context)) {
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
    _motion.dispose();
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
            colors: NamaaColors.of(context),
            pot: PotColors.of(context),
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

  /// The seed is ready to hop, and it is in the pot.
  final VoidCallback onTouch;

  /// The sway of the plant that is on its way.
  final NamaaPlantSway? _coming;
  final NamaaPlantSway _sway = NamaaPlantSway();

  /// Milliseconds since the page opened.
  double now;

  /// How much of the plant is wanted out, and how much is.
  double growth = 0;
  double _grown = 0, _speed = 0;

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

  /// The size of the pot while the seed presses it down.
  Size get squash {
    final t = from == null
        ? 1.0
        : ((now - PlantArrival.lands) / PlantArrival.squash).clamp(0.0, 1.0);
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
      _sway.live(now / 1000, dt);
      _speed += ((growth - _grown) * 70 - _speed * 11) * dt;
      _grown += _speed * dt;
    }
    notifyListeners();
    if (from != null &&
        (passes(PlantArrival.hops) || passes(PlantArrival.lands))) {
      onTouch();
    }
  }

  /// Everything is in its place, and still.
  void stand() {
    now = math.max(now, PlantArrival.lands + PlantArrival.squash);
    _sway.rest();
    _speed = 0;
    _grown = growth;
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
    return NamaaPlantPose(
      lean: sway.lean,
      small: sway.small + young * 16 + hidden * 26,
      big: sway.big - young * 12 - hidden * 14,
    );
  }
}

class PottedPlantPainter extends CustomPainter {
  PottedPlantPainter(
    this.motion, {
    required this.box,
    required this.colors,
    required this.pot,
  }) : super(repaint: motion);

  final PottedPlantMotion motion;
  final Rect box;
  final NamaaColors colors;
  final PotColors pot;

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
    canvas
      ..save()
      ..translate(0, (size.height - box.top + 20) * motion.potBelow);
    if (motion.size > 0) {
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
    final face = Paint()..color = pot.face;
    final side = Paint()..color = pot.side;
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
      old.box != box ||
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
