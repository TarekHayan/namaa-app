import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/identity_tokens.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/widgets/namaa_plant_points.dart';

/// How the plant of Namaa stands at one moment. The angles are in degrees, and
/// go to the right. All zeros is the approved mark.
@immutable
class NamaaPlantPose {
  const NamaaPlantPose({
    this.lean = 0,
    this.small = 0,
    this.big = 0,
    this.seed = 0,
  });

  /// It became the seed that it grows from.
  static const asSeed = NamaaPlantPose(seed: 1);

  final double lean;
  final double small;
  final double big;

  /// From 0, the plant, to 1, a seed.
  final double seed;
}

/// The plant of Namaa as one shape: it bends, and never comes apart.
abstract final class NamaaPlant {
  /// The side of the square that the mark is drawn in.
  static const double side = 200;

  /// Around what the plant grows in its square, as shares of it.
  static const Offset foot = Offset(0.52, 0.92);

  /// The seed, in the units of the shape.
  static const Offset seedMiddle = Offset(104, 98);
  static const double seedWidth = 20;

  static const double _scale = 1.18687;
  static const Offset _shift = Offset(-26.332, -28.882);

  static const Offset _smallJoint = Offset(97, 133);
  static const Offset _bigJoint = Offset(105, 114);
  static const Offset _base = Offset(100, 180);

  static final List<List<_Point>> _paths = [
    _read(NamaaPlantPoints.smallLight),
    _read(NamaaPlantPoints.bigLight),
    _read(NamaaPlantPoints.body),
  ];

  static List<_Point> _read(String points) => [
    for (final point in points.split(' '))
      _Point([for (final value in point.split(',')) double.parse(value)]),
  ];

  /// From 0 to 1 while [value] goes from [from] to [to], slowly at both ends.
  static double smooth(double from, double to, double value) {
    final t = ((value - from) / (to - from)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  /// A place of the shape, in its square of 200.
  static Offset inSquare(Offset point) => point * _scale + _shift;

  /// The width of the seed that a plant becomes whose square is [side] wide.
  static double seedWidthOf(double side) =>
      seedWidth * _scale * side / NamaaPlant.side;

  /// The outlines, in the order they are drawn: the light half of the small
  /// leaf, the light half of the big one, and all the rest.
  static List<List<Offset>> outlines(NamaaPlantPose pose) {
    final inward = smooth(0, 0.5, pose.seed);
    final early = smooth(0.14, 0.6, pose.seed);
    final late = smooth(0.22, 1, pose.seed);
    return [
      for (final path in _paths)
        [
          for (final point in path)
            _bend(point, pose, inward: inward, early: early, late: late),
        ],
    ];
  }

  static Offset _bend(
    _Point point,
    NamaaPlantPose pose, {
    required double inward,
    required double early,
    required double late,
  }) {
    var at = switch (point.part) {
      _Part.stem => point.at,
      _Part.small => _turn(point.at, _smallJoint, pose.small * point.bends),
      _Part.big => _turn(point.at, _bigJoint, pose.big * point.bends),
    };
    if (pose.lean != 0) {
      at = _turn(at, _base, pose.lean * smooth(0, 72, (at - _base).distance));
    }
    if (pose.seed == 0) return at;
    if (point.inside case final inside?) at += (inside - at) * inward;
    final height = point.inside?.dy ?? point.at.dy;
    final share = point.part == _Part.big
        ? late
        : late + (early - late) * smooth(112, 142, height);
    return at + (point.seed - at) * share;
  }

  static Offset _turn(Offset point, Offset around, double degrees) {
    if (degrees == 0) return point;
    final angle = degrees * math.pi / 180;
    final cos = math.cos(angle), sin = math.sin(angle);
    final from = point - around;
    return around +
        Offset(from.dx * cos - from.dy * sin, from.dx * sin + from.dy * cos);
  }

  /// Draws the plant in a square of [side], from its top left corner.
  static void paint(Canvas canvas, NamaaPlantPose pose, NamaaPlantInk ink) {
    canvas
      ..save()
      ..translate(_shift.dx, _shift.dy)
      ..scale(_scale);
    paintShape(canvas, pose, ink);
    canvas.restore();
  }

  /// Draws the plant in the units of its shape.
  static void paintShape(
    Canvas canvas,
    NamaaPlantPose pose,
    NamaaPlantInk ink,
  ) {
    for (final (i, points) in outlines(pose).indexed) {
      final path = Path()..addPolygon(points, true);
      final color = i < 2 ? ink.light : ink.dark;
      canvas
        ..drawPath(path, Paint()..color = color)
        // Closes the hair between two parts that touch.
        ..drawPath(
          path,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = 0.35,
        );
    }
  }
}

enum _Part { stem, small, big }

class _Point {
  _Point(List<double> values)
    : at = Offset(values[0], values[1]),
      part = _Part.values[values[2].toInt()],
      seed = Offset(values[3], values[4]),
      inside = values.length > 5 ? Offset(values[5], values[6]) : null;

  final Offset at;
  final _Part part;

  /// Where it is in the seed.
  final Offset seed;

  /// Where a point of the small leaf goes first, on its way to [seed].
  final Offset? inside;

  /// How much of the turn of its leaf it takes: nothing at the joint.
  late final double bends = switch (part) {
    _Part.stem => 0,
    _Part.small => NamaaPlant.smooth(
      5,
      72,
      (at - NamaaPlant._smallJoint).distance,
    ),
    _Part.big => NamaaPlant.smooth(
      5,
      104,
      (at - NamaaPlant._bigJoint).distance,
    ),
  };
}

/// The two colors of the plant. Both are solid, so leaves that cross leave no
/// mark on each other.
@immutable
class NamaaPlantInk {
  const NamaaPlantInk({required this.light, required this.dark});

  factory NamaaPlantInk.of(NamaaColors colors) => NamaaPlantInk(
    light: Color.alphaBlend(
      colors.text.withValues(alpha: IdentityColors.upperOpacity),
      colors.bg,
    ),
    dark: colors.text,
  );

  /// The light halves of the leaves.
  final Color light;
  final Color dark;

  @override
  bool operator ==(Object other) =>
      other is NamaaPlantInk && other.light == light && other.dark == dark;

  @override
  int get hashCode => Object.hash(light, dark);
}

/// Draws the plant in the whole of its square, and again with each new pose.
class NamaaPlantPainter extends CustomPainter {
  NamaaPlantPainter({required this.pose, required this.ink})
    : super(repaint: pose);

  final ValueListenable<NamaaPlantPose> pose;
  final NamaaPlantInk ink;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / NamaaPlant.side);
    NamaaPlant.paint(canvas, pose.value, ink);
    canvas.restore();
  }

  @override
  bool shouldRepaint(NamaaPlantPainter old) =>
      old.pose != pose || old.ink != ink;
}

/// The springs of a living plant: it leans to one side, and its leaves follow
/// later.
class NamaaPlantSway {
  NamaaPlantSway();

  NamaaPlantSway.from(NamaaPlantSway other)
    : _lean = other._lean.copy(),
      _small = other._small.copy(),
      _big = other._big.copy();

  _Spring _lean = _Spring(), _small = _Spring(), _big = _Spring();

  static const double _mostLean = 16, _mostLeaf = 22;

  NamaaPlantPose get pose => NamaaPlantPose(
    lean: _lean.at,
    small: _small.at.clamp(-_mostLeaf, _mostLeaf),
    big: _big.at.clamp(-_mostLeaf, _mostLeaf),
  );

  void rest() {
    _lean = _Spring();
    _small = _Spring();
    _big = _Spring();
  }

  /// Adds to the speed of each, in degrees in a second.
  void push(double lean, double small, double big) {
    _lean.speed += lean;
    _small.speed += small;
    _big.speed += big;
  }

  /// Lives on for [dt] seconds, leaning to [wants] degrees. [time] is in
  /// seconds.
  void live(double time, double dt, {double wants = 0}) {
    final goal = wants + math.sin(time * 1.1) * 1.1;
    _lean.step(goal.clamp(-_mostLean, _mostLean), dt, 60, 6);
    _small.step(-_lean.speed * 0.10 + math.sin(time * 1.4) * 1.2, dt, 120, 5);
    _big.step(
      -_lean.speed * 0.13 + math.sin(time * 1.2 + 1) * 1.4,
      dt,
      90,
      4.4,
    );
  }

  /// Comes to rest, for the plant that takes itself in.
  void settle(double dt) {
    _lean.step(0, dt, 60, 6);
    _small.step(-_lean.speed * 0.10, dt, 120, 7);
    _big.step(-_lean.speed * 0.13, dt, 90, 6);
  }
}

class _Spring {
  double at = 0;
  double speed = 0;

  _Spring copy() => _Spring()
    ..at = at
    ..speed = speed;

  void step(double to, double dt, double stiffness, double damping) {
    speed += ((to - at) * stiffness - speed * damping) * dt;
    at += speed * dt;
  }
}

/// Draws a ring that opens around [at] and fades. [t] goes from 0 to 1, and
/// [grows] is how many times 120 it ends at.
void paintNamaaRing(
  Canvas canvas,
  Offset at, {
  required double t,
  required double grows,
  required Color color,
}) {
  if (t < 0 || t > 1) return;
  final u = NamaaMotion.easeEnter.transform(t);
  final scale = 0.1 + (grows - 0.1) * u;
  canvas.drawCircle(
    at,
    59.5 * scale,
    Paint()
      ..color = color.withValues(alpha: 0.5 * (1 - u))
      ..style = PaintingStyle.stroke
      ..strokeWidth = scale,
  );
}

/// A living plant that goes from one page to the next, as it was when it left.
@immutable
class NamaaPlantOnItsWay {
  const NamaaPlantOnItsWay({
    required this.box,
    required this.scale,
    required this.sway,
    required this.ringAt,
    required this.ringSince,
  });

  /// Its square in the window, before it is scaled around [NamaaPlant.foot].
  final Rect box;
  final double scale;
  final NamaaPlantSway sway;

  /// The ring that was opening around it, for how many milliseconds.
  final Offset ringAt;
  final double ringSince;

  /// Where a place of the shape is in the window.
  Offset inWindow(Offset point) {
    final foot =
        box.topLeft +
        Offset(NamaaPlant.foot.dx * box.width, NamaaPlant.foot.dy * box.height);
    final at =
        box.topLeft +
        NamaaPlant.inSquare(point) * (box.width / NamaaPlant.side);
    return foot + (at - foot) * scale;
  }
}
