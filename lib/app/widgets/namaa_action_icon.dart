import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/widgets/namaa_svg_path.dart';

/// Icons that act out what just happened. Shapes follow Phosphor Light (MIT),
/// except [listIn] and [undo], which are drawn for Namaa.
enum NamaaActionIcons {
  sun(640),
  moon(880),
  trash(900, loop: 1400),
  bell(900),
  calendarDots(580),
  check(360),
  plus(360),
  briefcase(540),
  house(640),
  graduationCap(900),
  usersThree(480),
  heartbeat(760),
  envelope(640),
  phone(640),
  search(900, loop: 900),

  /// The search glass shaking its head: nothing was found.
  searchEmpty(480),
  one(520),
  pencil(900, loop: 1400),
  share(640, loop: 1400),
  warning(640),
  eye(360),
  listIn(2080, loop: 1600),
  undo(480);

  const NamaaActionIcons(int ms, {int? loop}) : _ms = ms, _loopMs = loop ?? ms;

  final int _ms;
  final int _loopMs;

  Duration get duration => Duration(milliseconds: _ms);
}

double _iconSize(BuildContext context, double? size) =>
    size ?? IconTheme.of(context).size ?? NamaaIconSize.md;

/// Draws one of [NamaaActionIcons] and moves it once each time [play] changes,
/// or without stopping while [loop] is true.
class NamaaActionIcon extends StatefulWidget {
  const NamaaActionIcon(
    this.icon, {
    super.key,
    this.play,
    this.playOnShow = false,
    this.loop = false,
    this.active = false,
    this.size,
    this.color,
    this.bold = false,
    this.semanticLabel,
  });

  final NamaaActionIcons icon;

  /// Any value. A new one starts the motion. False and null never do, so a
  /// choice moves its icon when it is made and not when it is undone.
  final Object? play;

  /// Moves as soon as it appears.
  final bool playOnShow;
  final bool loop;

  /// The chosen look: stars beside the moon, a line across the eye.
  final bool active;

  /// The size of the surrounding icons when null.
  final double? size;
  final Color? color;

  /// The heavier stroke of the check mark in small boxes.
  final bool bold;
  final String? semanticLabel;

  @override
  State<NamaaActionIcon> createState() => _NamaaActionIconState();
}

class _NamaaActionIconState extends State<NamaaActionIcon>
    with TickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    value: 1,
    duration: widget.icon.duration,
  );
  late final AnimationController _active = AnimationController(
    vsync: this,
    duration: NamaaMotion.baseEnter,
    value: widget.active ? 1 : 0,
  );
  bool _shown = false;

  @visibleForTesting
  bool get moves => _motion.isAnimating;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (still) {
      _motion
        ..stop()
        ..value = 1;
    } else if (widget.loop) {
      _loop();
    } else if (!_shown && widget.playOnShow) {
      _once();
    }
    _shown = true;
  }

  @override
  void didUpdateWidget(NamaaActionIcon old) {
    super.didUpdateWidget(old);
    final still = MediaQuery.disableAnimationsOf(context);
    if (old.active != widget.active) {
      if (still) {
        _active.value = widget.active ? 1 : 0;
      } else {
        _active.animateTo(widget.active ? 1 : 0);
      }
    }
    if (still) return;
    if (widget.loop) {
      if (!old.loop || old.icon != widget.icon) _loop();
    } else if ((old.play != widget.play &&
            widget.play != null &&
            widget.play != false) ||
        (widget.playOnShow && old.icon != widget.icon)) {
      _once();
    } else if (old.loop) {
      _motion
        ..stop()
        ..value = 1;
    }
  }

  void _once() {
    _motion
      ..duration = widget.icon.duration
      ..forward(from: 0);
  }

  void _loop() {
    _motion.repeat(period: Duration(milliseconds: widget.icon._loopMs));
  }

  @override
  void dispose() {
    _motion.dispose();
    _active.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final icon = RepaintBoundary(
      child: CustomPaint(
        size: Size.square(_iconSize(context, widget.size)),
        painter: _ActionIconPainter(
          icon: widget.icon,
          motion: _motion,
          active: _active,
          loop: widget.loop,
          color: widget.color ?? IconTheme.of(context).color!,
          stroke: widget.bold
              ? 24
              : widget.icon == NamaaActionIcons.undo
              ? 20 // It is only ever drawn very small.
              : 12,
        ),
      ),
    );
    return widget.semanticLabel == null
        ? ExcludeSemantics(child: icon)
        : Semantics(
            label: widget.semanticLabel,
            child: ExcludeSemantics(child: icon),
          );
  }
}

/// The check mark of a choice. It is drawn at the moment of choosing, and is
/// simply there when a screen opens on something already chosen.
class NamaaCheckMark extends StatefulWidget {
  const NamaaCheckMark({
    super.key,
    required this.shown,
    this.instead,
    this.before = 0,
    this.size,
    this.color,
    this.bold = false,
  });

  final bool shown;

  /// Takes the place of the mark while it is not [shown].
  final Widget? instead;

  /// The room before the mark, only while it is [shown].
  final double before;
  final double? size;
  final Color? color;
  final bool bold;

  @override
  State<NamaaCheckMark> createState() => _NamaaCheckMarkState();
}

class _NamaaCheckMarkState extends State<NamaaCheckMark> {
  bool _draws = false;

  @override
  void didUpdateWidget(NamaaCheckMark old) {
    super.didUpdateWidget(old);
    if (widget.shown && !old.shown) _draws = true;
  }

  @override
  Widget build(BuildContext context) => widget.shown
      ? Padding(
          padding: EdgeInsetsDirectional.only(start: widget.before),
          child: NamaaActionIcon(
            NamaaActionIcons.check,
            playOnShow: _draws,
            size: widget.size,
            color: widget.color,
            bold: widget.bold,
          ),
        )
      : widget.instead ?? const SizedBox.shrink();
}

/// A clock whose hands turn to [time] along the shortest way.
class NamaaClockIcon extends StatefulWidget {
  const NamaaClockIcon({super.key, this.time, this.size, this.color});

  final TimeOfDay? time;
  final double? size;
  final Color? color;

  @override
  State<NamaaClockIcon> createState() => _NamaaClockIconState();
}

class _NamaaClockIconState extends State<NamaaClockIcon> {
  late double _hour = _hourTurn(widget.time);
  late double _minute = _minuteTurn(widget.time);

  // Without a time the clock shows three o'clock, as the still icon does.
  static double _hourTurn(TimeOfDay? t) =>
      t == null ? 0.25 : (t.hour % 12) / 12 + t.minute / 720;
  static double _minuteTurn(TimeOfDay? t) => t == null ? 0 : t.minute / 60;

  static double _nearest(double from, double to) =>
      to + (from - to).roundToDouble();

  @override
  void didUpdateWidget(NamaaClockIcon old) {
    super.didUpdateWidget(old);
    _hour = _nearest(_hour, _hourTurn(widget.time));
    _minute = _nearest(_minute, _minuteTurn(widget.time));
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: TweenAnimationBuilder<Offset>(
      tween: Tween(end: Offset(_hour, _minute)),
      duration: NamaaMotion.of(context, NamaaMotion.calmEnter),
      curve: NamaaMotion.easeEnter,
      builder: (context, turns, _) => CustomPaint(
        size: Size.square(_iconSize(context, widget.size)),
        painter: _ClockPainter(
          hour: turns.dx,
          minute: turns.dy,
          color: widget.color ?? IconTheme.of(context).color!,
        ),
      ),
    ),
  );
}

/// A calendar with the chosen day written in it. The number drops in when it
/// changes.
class NamaaCalendarIcon extends StatelessWidget {
  const NamaaCalendarIcon({super.key, this.day, this.size, this.color});

  final int? day;
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? IconTheme.of(context).color!;
    final size = _iconSize(context, this.size);
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _CalendarPainter(color),
        child: SizedBox.square(
          dimension: size,
          child: day == null
              ? null
              : TweenAnimationBuilder<double>(
                  key: ValueKey(day),
                  tween: Tween(begin: 0, end: 1),
                  duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
                  curve: NamaaMotion.easeEnter,
                  builder: (context, t, _) => CustomPaint(
                    painter: _DayPainter(
                      day: day!,
                      t: t,
                      color: color,
                      family: DefaultTextStyle.of(context).style.fontFamily,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _DayPainter extends CustomPainter {
  _DayPainter({
    required this.day,
    required this.t,
    required this.color,
    required this.family,
  });

  final int day;
  final double t;
  final Color color;
  final String? family;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 256;
    final text = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: '$day',
        style: TextStyle(
          fontFamily: family,
          fontSize: 92 * unit,
          fontWeight: FontWeight.w500,
          height: 1,
          color: color.withValues(alpha: color.a * t),
        ),
      ),
    )..layout();
    text.paint(
      canvas,
      Offset(
        (size.width - text.width) / 2,
        152 * unit - text.height / 2 - 40 * unit * (1 - t),
      ),
    );
    text.dispose();
  }

  @override
  bool shouldRepaint(_DayPainter old) =>
      old.day != day || old.t != t || old.color != color;
}

/// Paints on a 256 × 256 board, as the icon files do.
abstract class _BoardPainter extends CustomPainter {
  _BoardPainter({required this.color, this.stroke = 12, super.repaint});

  final Color color;
  final double stroke;

  late Canvas _canvas;

  static final Map<String, Path> _paths = {};
  static Path _path(String data) =>
      _paths.putIfAbsent(data, () => namaaSvgPath(data));

  void draw();

  @override
  void paint(Canvas canvas, Size size) {
    _canvas = canvas;
    canvas
      ..save()
      ..scale(size.width / 256);
    draw();
    canvas.restore();
  }

  Paint _paint(double opacity) => Paint()
    ..color = color.withValues(alpha: color.a * opacity.clamp(0, 1))
    ..style = PaintingStyle.stroke
    ..strokeWidth = stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  /// Draws [data], or its first part when [drawn] is below one.
  void line(String data, {double opacity = 1, double drawn = 1}) =>
      _stroke(_path(data), opacity, drawn);

  void circle(
    double x,
    double y,
    double r, {
    double opacity = 1,
    double drawn = 1,
  }) {
    if (drawn >= 1) {
      _canvas.drawCircle(Offset(x, y), r, _paint(opacity));
    } else if (drawn > 0) {
      _canvas.drawArc(
        Rect.fromCircle(center: Offset(x, y), radius: r),
        -math.pi / 2,
        2 * math.pi * drawn,
        false,
        _paint(opacity),
      );
    }
  }

  void dot(double x, double y, double r, {double opacity = 1}) =>
      _canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()..color = color.withValues(alpha: color.a * opacity.clamp(0, 1)),
      );

  void box(double x, double y, double w, double h, double r) =>
      _canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
        _paint(1),
      );

  void _stroke(Path path, double opacity, double drawn) {
    if (opacity <= 0 || drawn <= 0) return;
    if (drawn >= 1) {
      _canvas.drawPath(path, _paint(opacity));
      return;
    }
    for (final ui.PathMetric part in path.computeMetrics()) {
      _canvas.drawPath(
        part.extractPath(0, part.length * drawn),
        _paint(opacity),
      );
    }
  }

  /// Runs [body] moved, turned and scaled around ([ox], [oy]), in CSS order.
  void moved(
    VoidCallback body, {
    double x = 0,
    double y = 0,
    double turn = 0,
    double scaleX = 1,
    double scaleY = 1,
    double ox = 128,
    double oy = 128,
  }) {
    _canvas
      ..save()
      ..translate(ox + x, oy + y)
      ..rotate(turn * math.pi / 180)
      ..scale(scaleX, scaleY)
      ..translate(-ox, -oy);
    body();
    _canvas.restore();
  }
}

class _ClockPainter extends _BoardPainter {
  _ClockPainter({
    required this.hour,
    required this.minute,
    required super.color,
  });

  final double hour;
  final double minute;

  @override
  void draw() {
    circle(128, 128, 96);
    moved(() => line('M128 128L128 72'), turn: minute * 360);
    moved(() => line('M128 128L128 80'), turn: hour * 360);
  }

  @override
  bool shouldRepaint(_ClockPainter old) =>
      old.hour != hour || old.minute != minute || old.color != color;
}

const _calendarLines = ['M176 24L176 56', 'M80 24L80 56', 'M40 88L216 88'];

class _CalendarPainter extends _BoardPainter {
  _CalendarPainter(Color color) : super(color: color);

  @override
  void draw() {
    box(40, 40, 176, 176, 8);
    _calendarLines.forEach(line);
  }

  @override
  bool shouldRepaint(_CalendarPainter old) => old.color != color;
}

class _ActionIconPainter extends _BoardPainter {
  _ActionIconPainter({
    required this.icon,
    required this.motion,
    required this.active,
    required this.loop,
    required super.color,
    required super.stroke,
  }) : super(repaint: Listenable.merge([motion, active]));

  final NamaaActionIcons icon;
  final Animation<double> motion;
  final Animation<double> active;
  final bool loop;

  static const _enter = NamaaMotion.easeEnter;
  static const _out = Curves.easeOut;
  static const _inOut = Curves.easeInOut;

  int get _total => loop ? icon._loopMs : icon._ms;
  double get _now => motion.value * _total;

  /// The value of a keyframe track now. [at] are the stops from 0 to 1, and
  /// [curve] eases between each two of them, as CSS does.
  double _key(
    int ms,
    Curve curve,
    List<double> at,
    List<double> values, {
    int delay = 0,
  }) {
    final p = _progress(ms, delay);
    for (var i = 1; i < at.length; i++) {
      if (p <= at[i]) {
        final part = (p - at[i - 1]) / (at[i] - at[i - 1]);
        return ui.lerpDouble(
          values[i - 1],
          values[i],
          curve.transform(part.clamp(0, 1)),
        )!;
      }
    }
    return values.last;
  }

  double _progress(int ms, int delay) => ((_now - delay) / ms).clamp(0.0, 1.0);

  /// From [from] to rest.
  double _in(int ms, Curve curve, double from, double to, {int delay = 0}) =>
      _key(ms, curve, const [0, 1], [from, to], delay: delay);

  /// Up to three rows that write themselves one after the other.
  double _row(int index) {
    if (!loop) return 1;
    final ms = _now - 240 * index;
    return ms < 0 ? 0 : ms / 1600;
  }

  @override
  void draw() {
    switch (icon) {
      case NamaaActionIcons.sun:
        final shift = _in(640, _enter, 0.35 * 256, 0);
        moved(() {
          final opacity = _in(640, _enter, 0, 1);
          final scale = _in(640, _enter, 0.55, 1);
          moved(
            () {
              for (final ray in const [
                'M128 40L128 16', 'M64 64L48 48', 'M40 128L16 128', //
                'M64 192L48 208', 'M128 216L128 240', 'M192 192L208 208',
                'M216 128L240 128', 'M192 64L208 48',
              ]) {
                line(ray, opacity: opacity);
              }
            },
            turn: _in(640, _enter, -60, 0),
            scaleX: scale,
            scaleY: scale,
          );
          circle(128, 128, 56);
        }, y: shift);
      case NamaaActionIcons.moon:
        moved(
          () => line(
            'M108.11 28.11A96.09 96.09 0 0 0 227.89 147.89 '
            'A96 96 0 1 1 108.11 28.11Z',
            opacity: _in(640, _enter, 0, 1),
          ),
          y: _in(640, _enter, 60, 0),
          turn: _in(640, _enter, -50, 0),
        );
        for (final (x, y, r, delay) in const [
          (176.0, 60.0, 10.0, 260),
          (214.0, 98.0, 7.0, 400),
        ]) {
          final size = _key(
            480,
            _out,
            const [0, 0.6, 1],
            const [0, 1.5, 1],
            delay: delay,
          );
          dot(x, y, r * size, opacity: active.value);
        }
      case NamaaActionIcons.trash:
        final ms = _total;
        const lid = [0.0, 0.25, 0.65, 1.0];
        moved(
          () {
            line('M216 56L40 56');
            line('M168 56V40a16 16 0 0 0-16-16h-48a16 16 0 0 0-16 16v16');
          },
          y: _key(ms, _inOut, lid, const [0, -14, -14, 0]),
          turn: _key(ms, _inOut, lid, const [0, 16, 16, 0]),
          ox: 212,
          oy: 56,
        );
        line('M200 56V208a8 8 0 0 1-8 8H64a8 8 0 0 1-8-8V56');
        final drop = _key(
          ms,
          _inOut,
          const [0, 0.2, 0.65, 1],
          const [0, 0, 6, 0],
        );
        moved(() {
          line('M104 104L104 168');
          line('M152 104L152 168');
        }, y: drop);
      case NamaaActionIcons.bell:
        moved(
          () => line(
            'M56 104a72 72 0 0 1 144 0c0 35.82 8.3 64.6 14.9 76'
            'a8 8 0 0 1-6.9 12H48a8 8 0 0 1-6.88-12'
            'C47.71 168.6 56 139.81 56 104Z',
          ),
          turn: _key(
            900,
            _out,
            const [0, 0.15, 0.35, 0.55, 0.75, 1],
            const [0, 14, -11, 7, -3, 0],
          ),
          oy: 28,
        );
        moved(
          () => line('M96 192a32 32 0 0 0 64 0'),
          turn: _key(
            900,
            _out,
            const [0, 0.22, 0.42, 0.62, 0.8, 1],
            const [0, 17, -14, 8, -3, 0],
          ),
          oy: 28,
        );
      case NamaaActionIcons.calendarDots:
        box(40, 40, 176, 176, 8);
        _calendarLines.forEach(line);
        for (final (i, (x, y)) in const [
          (128.0, 132.0),
          (172.0, 132.0),
          (84.0, 172.0),
          (128.0, 172.0),
          (172.0, 172.0),
        ].indexed) {
          final size = _key(
            300,
            _out,
            const [0, 0.7, 1],
            const [0, 1.35, 1],
            delay: 70 * i,
          );
          final shown = _key(
            300,
            _out,
            const [0, 1],
            const [0, 1],
            delay: 70 * i,
          );
          dot(x, y, 11 * size, opacity: shown);
        }
      case NamaaActionIcons.check:
        line('M40 144l56 56L224 72', drawn: _in(360, _enter, 0, 1));
      case NamaaActionIcons.plus:
        moved(() {
          line('M40 128L216 128');
          line('M128 40L128 216');
        }, turn: _in(360, _enter, -90, 0));
      case NamaaActionIcons.briefcase:
        box(32, 64, 192, 144, 8);
        const at = [0.0, 0.4, 1.0];
        const up = [0.0, -14.0, 0.0];
        moved(
          () => line('M168 64V48a16 16 0 0 0-16-16h-48a16 16 0 0 0-16 16v16'),
          y: _key(480, _out, at, up),
        );
        line(
          'M224 118.31A191.09 191.09 0 0 1 128 144'
          'a191.14 191.14 0 0 1-96-25.68',
        );
        moved(
          () => line('M112 112L144 112'),
          y: _key(480, _out, at, up, delay: 60),
        );
      case NamaaActionIcons.house:
        line(
          'M104 216H40v-96a8 8 0 0 1 2.34-5.66l80-80a8 8 0 0 1 11.32 0'
          'l80 80A8 8 0 0 1 216 120v96h-64',
        );
        moved(
          () => line('M104 216v-64h48v64'),
          scaleX: _key(
            640,
            _inOut,
            const [0, 0.35, 0.6, 1],
            const [1, 0.25, 0.25, 1],
          ),
          ox: 104,
          oy: 184,
        );
      case NamaaActionIcons.graduationCap:
        moved(() {
          line('M8 96l120-64 120 64-120 64Z');
          line(
            'M216 113.07v53.22a8.09 8.09 0 0 1-2 5.31'
            'c-11.3 12.59-38.9 36.4-86 36.4c-47.1 0-74.68-23.81-86-36.4'
            'a8.09 8.09 0 0 1-2-5.31v-53.22',
          );
          line('M128 96L184 125.87');
          moved(
            () => line('M184 125.87L184 240'),
            turn: _key(
              900,
              _out,
              const [0, 0.25, 0.5, 0.75, 1],
              const [0, 16, -11, 5, 0],
            ),
            ox: 184,
            oy: 126,
          );
        }, y: _key(640, _out, const [0, 0.35, 1], const [0, -18, 0]));
      case NamaaActionIcons.usersThree:
        circle(128, 140, 40);
        line('M70.4 216a64.07 64.07 0 0 1 115.2 0');
        final away = _in(480, _enter, 40, 0);
        final opacity = _in(480, _enter, 0, 1);
        moved(() {
          line('M12 140a59.86 59.86 0 0 1 48-24', opacity: opacity);
          line('M60 116A32 32 0 1 1 91.4 78', opacity: opacity);
        }, x: -away);
        moved(() {
          line('M196 116a59.86 59.86 0 0 1 48 24', opacity: opacity);
          line('M164.6 78A32 32 0 1 1 196 116', opacity: opacity);
        }, x: away);
      case NamaaActionIcons.heartbeat:
        final beat = _key(
          760,
          _inOut,
          const [0, 0.2, 0.4, 0.6, 0.8, 1],
          const [1, 1.09, 1, 1.09, 1, 1],
        );
        moved(
          () => line(
            'M24 104c0-.7 0-1.3 0-2a54 54 0 0 1 54-54c22.6 0 41.9 12.3 50 32 '
            'c8.1-19.7 27.4-32 50-32a54 54 0 0 1 54 54c0 66-104 122-104 122 '
            'c0 0-42-22.6-72.6-56',
          ),
          scaleX: beat,
          scaleY: beat,
          oy: 132,
        );
        line('M32 136h40l16-24 32 48 16-24h24', drawn: _in(640, _out, 0, 1));
      case NamaaActionIcons.envelope:
        line('M32 56h192v136a8 8 0 0 1-8 8H40a8 8 0 0 1-8-8Z');
        moved(
          () => line('M224 56l-96 88-96-88'),
          scaleY: _key(
            640,
            _inOut,
            const [0, 0.35, 0.55, 1],
            const [1, -0.45, -0.45, 1],
          ),
          oy: 56,
        );
      case NamaaActionIcons.phone:
        moved(
          () {
            box(64, 24, 128, 208, 16);
            line('M64 56L192 56');
            line('M64 200L192 200');
          },
          turn: _key(
            480,
            Curves.linear,
            const [0, 0.15, 0.3, 0.45, 0.6, 0.75, 0.9, 1],
            const [0, 5, -5, 5, -5, 5, -5, 0],
          ),
        );
        final wave = _key(
          640,
          _out,
          const [0, 0.3, 0.6, 1],
          const [0, 1, 1, 0],
        );
        line('M36 96q-10 32 0 64', opacity: wave);
        line('M220 96q10 32 0 64', opacity: wave);
      case NamaaActionIcons.search:
        const at = [0.0, 0.25, 0.5, 0.75, 1.0];
        _glass(
          _key(900, _inOut, at, const [0, -14, 4, 16, 0]),
          _key(900, _inOut, at, const [0, 6, 18, -6, 0]),
        );
      case NamaaActionIcons.searchEmpty:
        _glass(
          _key(
            480,
            _inOut,
            const [0, 0.2, 0.4, 0.6, 0.8, 1],
            const [0, -12, 12, -12, 12, 0],
          ),
          0,
        );
      case NamaaActionIcons.one:
        circle(128, 128, 96, drawn: _in(480, _out, 0, 1));
        line('M108 96l24-16v96', drawn: _in(360, _out, 0, 1, delay: 160));
      case NamaaActionIcons.pencil:
        final ms = _total;
        const at = [0.0, 0.2, 0.4, 0.6, 0.8, 1.0];
        moved(
          () {
            line(
              'M92.69 216H48a8 8 0 0 1-8-8v-44.69a8 8 0 0 1 2.34-5.65'
              'L165.66 34.34a8 8 0 0 1 11.31 0L221.66 79a8 8 0 0 1 0 11.31'
              'L98.34 213.66A8 8 0 0 1 92.69 216Z',
            );
            line('M136 64L192 120');
          },
          x: _key(ms, _inOut, at, const [0, 8, 28, 52, 64, 0]),
          turn: _key(ms, _inOut, at, const [0, -4, 4, -4, 0, 0]),
          ox: 40,
          oy: 216,
        );
        line(
          'M112 228L216 228',
          drawn: _key(ms, _inOut, const [0, 0.8, 1], const [0, 1, 1]),
          opacity: _key(ms, _inOut, const [0, 0.8, 1], const [1, 1, 0]),
        );
      case NamaaActionIcons.share:
        final ms = _total;
        final drawn = _key(ms, _out, const [0, 0.5, 1], const [0, 1, 1]);
        line('M94.3 108.5L145.7 75.5', drawn: drawn);
        line('M94.3 147.5L145.7 180.5', drawn: drawn);
        circle(64, 128, 36);
        final size = _key(
          ms,
          _out,
          const [0, 0.25, 0.6, 0.8, 1],
          const [0.5, 0.5, 1.12, 1, 1],
        );
        circle(176, 56, 36 * size);
        circle(176, 200, 36 * size);
      case NamaaActionIcons.warning:
        circle(128, 128, 96);
        final opacity = _key(640, _out, const [0, 0.4, 1], const [0, 1, 1]);
        moved(() {
          line('M128 136L128 80', opacity: opacity);
          dot(128, 172, 9, opacity: opacity);
        }, y: _key(640, _out, const [0, 0.4, 0.7, 1], const [-18, 8, -3, 0]));
      case NamaaActionIcons.eye:
        moved(() {
          line(
            'M128 56C48 56 16 128 16 128 C16 128 48 200 128 200 '
            'C208 200 240 128 240 128 C240 128 208 56 128 56Z',
          );
          circle(128, 128, 40);
        }, scaleY: _key(360, _inOut, const [0, 0.45, 1], const [1, 0.1, 1]));
        line('M48 40L208 216', drawn: _enter.transform(active.value));
      case NamaaActionIcons.listIn:
        for (final (i, y) in const [64, 128, 192].indexed) {
          final p = _row(i);
          final drawn = _out.transform((p / 0.22).clamp(0, 1));
          final fade = 1 - _out.transform(((p - 0.8) / 0.2).clamp(0, 1));
          line('M96 ${y}L216 $y', drawn: drawn, opacity: loop ? fade : 1);
          dot(
            48,
            y.toDouble(),
            10,
            opacity: loop ? _out.transform((p / 0.1).clamp(0, 1)) * fade : 1,
          );
        }
      case NamaaActionIcons.undo:
        moved(() {
          line('M80 100H40V60');
          line('M44 100A88 88 0 1 1 72 194');
        }, turn: _in(480, _enter, 180, 0));
    }
  }

  void _glass(double x, double y) => moved(
    () {
      circle(112, 112, 80);
      line('M168.57 168.57L224 224');
    },
    x: x,
    y: y,
  );

  @override
  bool shouldRepaint(_ActionIconPainter old) =>
      old.icon != icon ||
      old.loop != loop ||
      old.color != color ||
      old.stroke != stroke;
}
