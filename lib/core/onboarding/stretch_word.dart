import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/core/onboarding/stretch_shape.dart';

/// The spring of the width of a word, and of its place and size.
const SpringDescription stretchWidthSpring = SpringDescription(
  mass: 1,
  stiffness: 190,
  damping: 20,
);
const SpringDescription stretchPlaceSpring = SpringDescription(
  mass: 1,
  stiffness: 170,
  damping: 25,
);

/// Holds a word by the edge it is written from and by its baseline, so that both
/// stay put while its width and size change.
class StretchAnchor {
  const StretchAnchor({
    required this.edge,
    required this.rightward,
    required this.baseline,
  });

  /// Where the word begins, asked at every frame.
  final double Function() edge;

  /// The word goes to the right of [edge].
  final bool rightward;
  final double baseline;
}

/// Where a word goes: the middle of its line, how wide the line is, and the
/// biggest size there.
@immutable
class StretchRoom {
  const StretchRoom({
    required this.middle,
    required this.width,
    required this.maxSize,
    this.grow,
    this.anchor,
  });

  /// With an [anchor], where the word ends up.
  final Offset middle;
  final double width;
  final double maxSize;

  /// How much a word that cannot stretch grows, in place of
  /// [StretchShape.grow].
  final double? grow;
  final StretchAnchor? anchor;

  @override
  bool operator ==(Object other) =>
      other is StretchRoom &&
      middle == other.middle &&
      width == other.width &&
      maxSize == other.maxSize &&
      grow == other.grow;

  @override
  int get hashCode => Object.hash(middle, width, maxSize, grow);
}

/// The word, its place, width and size, each on a spring that starts from where
/// it is and how fast it goes.
class StretchController extends ChangeNotifier {
  StretchController({required TickerProvider vsync, String text = ''})
    : _shape = StretchShape.measure(text) {
    _ticker = vsync.createTicker(_tick);
  }

  late final Ticker _ticker;
  StretchShape _shape;
  StretchRoom? _room;
  bool _still = false;

  /// Seconds since the ticker started.
  double _now = 0;

  final _x = _Sprung(), _y = _Sprung(), _width = _Sprung(), _size = _Sprung();

  List<_Sprung> get _all => [_x, _y, _width, _size, _held];

  StretchShape get shape => _shape;
  String get text => _shape.text;

  /// How much of its place the anchor decides.
  final _held = _Sprung(distance: 0.001, speed: 0.01);
  StretchAnchor? _anchor;

  Offset get middle {
    final sprung = Offset(_x.value, _y.value);
    final anchor = _anchor;
    if (anchor == null) return sprung;
    final half = width / 2;
    return Offset.lerp(
      sprung,
      Offset(
        anchor.edge() + (anchor.rightward ? half : -half),
        anchor.baseline - size * 0.25,
      ),
      _held.value,
    )!;
  }

  /// Draws again, as when what its anchor follows has moved.
  void poke() => notifyListeners();

  /// Takes at once what is over [width] out of the word, which still goes
  /// where it was going.
  void shrinkTo(double width) {
    if (this.width <= width) return;
    final natural = _shape.natural;
    if (natural * size > width) {
      _size.pull(width / natural, stretchPlaceSpring, _now);
    }
    _width.pull(width, stretchWidthSpring, _now);
    _run();
    notifyListeners();
  }

  double get size => _size.value;

  /// Never narrower than the word is written.
  double get width {
    final normal = _shape.natural * size;
    return _shape.stretches ? math.max(_width.value, normal) : normal;
  }

  /// Reduce motion: everything goes at once.
  set still(bool value) {
    if (value == _still) return;
    _still = value;
    if (!value) return;
    for (final each in _all) {
      each.jump(each.target);
    }
    _ticker.stop();
    _now = 0;
    notifyListeners();
  }

  /// Changes the word, in the same frame: it never leaves its line while it is
  /// typed. [after] forces where it stretches, and without [stretch] it never
  /// does.
  void setText(String text, {int? after, bool stretch = true}) {
    if (text == _shape.text &&
        (after == null || after == _shape.after) &&
        (stretch || !_shape.stretches)) {
      return;
    }
    final old = _shape;
    _shape = StretchShape.measure(text, after: after, stretch: stretch);
    final stretched = old.stretches;
    old.dispose();
    final room = _room;
    if (room != null) {
      final natural = _shape.natural;
      if (natural * size > room.width) {
        _size.jump(room.width / natural);
        _width.jump(room.width);
      }
      if (!stretched || _width.value < natural * size) {
        _width.jump(natural * size);
      }
      _go(room, now: false);
    }
    notifyListeners();
  }

  /// Goes to [room]. The first time, and with [now], at once.
  void fitInto(StretchRoom room, {bool now = false}) {
    final first = _room == null;
    _room = room;
    _go(room, now: now || first);
    notifyListeners();
  }

  void _go(StretchRoom room, {required bool now}) {
    final fit = fitWord(
      natural: _shape.natural,
      stretches: _shape.stretches,
      room: room.width,
      maxSize: room.maxSize,
      grow: room.grow ?? _shape.grow,
    );
    final anchor = room.anchor;
    if (anchor == null) {
      if (_anchor != null) {
        // It leaves from where it is.
        final from = middle;
        _x.jump(from.dx);
        _y.jump(from.dy);
        _anchor = null;
        _held.jump(0);
      }
    } else {
      _anchor = anchor;
    }
    final goals = [
      (_x, room.middle.dx, stretchPlaceSpring),
      (_y, room.middle.dy, stretchPlaceSpring),
      (_size, fit.size, stretchPlaceSpring),
      (_width, fit.width, stretchWidthSpring),
      if (anchor != null) (_held, 1.0, stretchPlaceSpring),
    ];
    for (final (value, target, spring) in goals) {
      if (now || _still) {
        value.jump(target);
      } else {
        value.spring(spring, target, _now);
      }
    }
    if (now || _still) {
      _ticker.stop();
      _now = 0;
    } else {
      _run();
    }
  }

  void _run() {
    if (_ticker.isActive) return;
    if (_all.every((each) => !each.moving)) return;
    _ticker.start();
  }

  void _tick(Duration elapsed) {
    _now = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    var moving = false;
    for (final each in _all) {
      each.step(_now);
      moving |= each.moving;
    }
    if (!moving) {
      _ticker.stop();
      _now = 0;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _shape.dispose();
    super.dispose();
  }
}

/// One number on a spring.
class _Sprung {
  _Sprung({this._distance = 0.2, this._speed = 2});

  /// Within these it has arrived.
  final double _distance, _speed;
  double value = 0, velocity = 0, target = 0;
  SpringSimulation? _simulation;
  double _since = 0;

  bool get moving => _simulation != null;

  void jump(double to) {
    value = target = to;
    velocity = 0;
    _simulation = null;
  }

  void spring(SpringDescription spring, double to, double now) {
    if (to == target && (moving || value == to)) return;
    target = to;
    _since = now;
    _simulation = SpringSimulation(
      spring,
      value,
      to,
      velocity,
      tolerance: Tolerance(distance: _distance, velocity: _speed),
    );
  }

  /// Moves at once to [from], and goes on from there to its target.
  void pull(double from, SpringDescription way, double now) {
    final goal = target;
    jump(from);
    spring(way, goal, now);
  }

  void step(double now) {
    final simulation = _simulation;
    if (simulation == null) return;
    final time = now - _since;
    if (simulation.isDone(time)) {
      jump(target);
    } else {
      value = simulation.x(time);
      velocity = simulation.dx(time);
    }
  }
}

/// The color that a word is in.
enum StretchInk {
  written,

  /// The line is empty.
  faint,

  /// Not the chosen one, back on the step of the choice.
  unchosen,
  missing;

  Color of(NamaaColors colors) => switch (this) {
    written => colors.text,
    faint => _over(colors, 0.22),
    unchosen => _over(colors, 0.38),
    missing => colors.danger,
  };

  static Color _over(NamaaColors colors, double share) =>
      Color.alphaBlend(colors.text.withValues(alpha: share), colors.bg);
}

/// A word that stretches with the kashida. It fills its parent, and is drawn
/// where [controller] says, in the coordinates of that box.
class StretchWord extends StatefulWidget {
  const StretchWord({
    super.key,
    required this.controller,
    this.ink = StretchInk.written,
  });

  final StretchController controller;
  final StretchInk ink;

  @override
  State<StretchWord> createState() => _StretchWordState();
}

class _StretchWordState extends State<StretchWord> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.controller.still = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void didUpdateWidget(StretchWord old) {
    super.didUpdateWidget(old);
    widget.controller.still = MediaQuery.disableAnimationsOf(context);
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: widget.ink.of(NamaaColors.of(context))),
        duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
        builder: (context, color, _) => CustomPaint(
          size: Size.infinite,
          painter: StretchWordPainter(widget.controller, color!),
        ),
      ),
    ),
  );
}

class StretchWordPainter extends CustomPainter {
  StretchWordPainter(this.controller, this.color) : super(repaint: controller);

  final StretchController controller;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => controller.shape.paint(
    canvas,
    middle: controller.middle,
    width: controller.width,
    size: controller.size,
    color: color,
  );

  @override
  bool shouldRepaint(StretchWordPainter old) =>
      color != old.color || controller != old.controller;
}
