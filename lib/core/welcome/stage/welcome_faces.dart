import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/core/welcome/logic/welcome_state.dart';
import 'package:namaa/core/welcome/stage/welcome_names.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// The colors inside a piece. They turn over when it is chosen.
@immutable
class WelcomeInk {
  const WelcomeInk({
    required this.surface,
    required this.ink,
    required this.quiet,
    required this.empty,
    required this.mark,
  });

  /// [chosen] goes from 0 to 1.
  factory WelcomeInk.of(NamaaColors colors, double chosen) {
    Color between(Color a, Color b) => Color.lerp(a, b, chosen)!;
    return WelcomeInk(
      surface: between(colors.fill, colors.text),
      ink: between(colors.text, colors.bg),
      quiet: between(colors.line, colors.onPrimary2),
      empty: between(colors.softPress, colors.bg.withValues(alpha: 0.26)),
      mark: between(colors.fill, colors.text),
    );
  }

  final Color surface;
  final Color ink;

  /// Thin lines.
  final Color quiet;

  /// What is not filled yet.
  final Color empty;

  /// The check mark, on [ink].
  final Color mark;

  @override
  bool operator ==(Object other) =>
      other is WelcomeInk &&
      other.surface == surface &&
      other.ink == ink &&
      other.quiet == quiet &&
      other.empty == empty;

  @override
  int get hashCode => Object.hash(surface, ink, quiet, empty);
}

/// Goes from 0 to 1 when [on] becomes true, after [wait].
class WelcomeTurn extends StatelessWidget {
  const WelcomeTurn({
    super.key,
    required this.on,
    this.ms = 360,
    this.wait = 0,
    this.curve = NamaaMotion.easeEnter,
    required this.builder,
  });

  final bool on;
  final int ms;
  final int wait;
  final Curve curve;
  final Widget Function(BuildContext context, double t) builder;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween<double>(end: on ? 1 : 0),
    duration: NamaaMotion.of(context, Duration(milliseconds: ms + wait)),
    curve: Interval(wait / (ms + wait), 1, curve: curve),
    builder: (context, t, _) => builder(context, t),
  );
}

/// The drawing of one piece. It comes to life when [live].
class WelcomeFace extends StatelessWidget {
  const WelcomeFace(
    this.piece, {
    super.key,
    required this.live,
    required this.ink,
    this.tasks = const [],
  });

  final WelcomePiece piece;
  final bool live;
  final WelcomeInk ink;
  final List<bool> tasks;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final size = box.biggest;
      if (size.width <= 0 || size.height <= 0) return const SizedBox.shrink();
      return Center(
        child: switch (piece) {
          WelcomePiece.tasks => WelcomeTasks(
            room: size,
            width: math.min(size.width * 0.78, 240),
            ink: ink,
            ticked: tasks,
          ),
          WelcomePiece.worship => _worship(size),
          WelcomePiece.money => _money(size),
          WelcomePiece.training => WelcomeTraining(
            room: size,
            live: live,
            ink: ink,
          ),
          WelcomePiece.dates => _dates(size),
          WelcomePiece.projects => _projects(context, size),
          WelcomePiece.reading => NamaaIcon(
            piece.icon,
            size: math.min(size.width * 0.5, size.height * 0.94),
            color: ink.ink,
          ),
          WelcomePiece.habits => _habits(size),
        },
      );
    },
  );

  Widget _worship(Size room) {
    final width = [
      room.width * 0.84,
      room.height * 1.65,
      240.0,
    ].reduce(math.min);
    return SizedBox(
      width: width,
      height: width * 0.56,
      child: WelcomeTurn(
        on: live,
        ms: 1400,
        curve: NamaaMotion.easeMorph,
        builder: (context, t) => CustomPaint(
          painter: _SunPainter(ink, 24 + (132 - 24) * t),
          child: Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: EdgeInsets.only(left: width * 0.26, top: width * 0.084),
              child: NamaaIcon(piece.icon, size: width * 0.48, color: ink.ink),
            ),
          ),
        ),
      ),
    );
  }

  Widget _money(Size room) {
    final size = (room.height * 0.46).clamp(20.0, 36.0);
    final tall = room.height >= 120 && room.width <= 220;
    final icon = NamaaIcon(piece.icon, size: size * 1.35, color: ink.ink);
    final sum = Text(
      '1,250',
      textDirection: TextDirection.ltr,
      style: TextStyle(
        fontFamily: NamaaText.family,
        fontSize: size,
        height: 1.2,
        fontWeight: FontWeight.w500,
        color: ink.ink,
      ),
    );
    // In a low piece it goes a little over its room.
    return OverflowBox(
      maxHeight: double.infinity,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Flex(
          direction: tall ? Axis.vertical : Axis.horizontal,
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [if (tall || room.width > 120) icon, sum],
        ),
      ),
    );
  }

  Widget _dates(Size room) => WelcomeTurn(
    on: live,
    ms: 640,
    builder: (context, t) => CustomPaint(
      size: Size.square(math.min(room.width * 0.56, room.height * 0.96)),
      painter: _CalendarPainter(ink, t),
    ),
  );

  Widget _projects(BuildContext context, Size room) {
    final width = math.min(room.width * 0.66, room.height * 1.18);
    return Transform.flip(
      flipX: Directionality.of(context) == TextDirection.rtl,
      child: WelcomeTurn(
        on: live,
        ms: 1200,
        wait: 200,
        curve: NamaaMotion.easeMorph,
        builder: (context, t) => CustomPaint(
          size: Size(width, width * 60 / 76),
          painter: _BoardPainter(ink, t),
        ),
      ),
    );
  }

  Widget _habits(Size room) {
    final row = room.height <= 80;
    final group = !row && room.width <= 200 && room.height >= 100;
    final size = group
        ? 24.0
        : row
        ? [room.width * 0.14, room.height * 0.54, 30.0].reduce(math.min)
        : math.min(room.height * 0.52, room.width * 0.13).clamp(20.0, 40.0);
    return SizedBox(
      width: group ? 92 : null,
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: row ? 6 : 8,
        runSpacing: 8,
        children: [
          for (var i = 0; i < 5; i++)
            WelcomeTurn(
              on: live && i < 4,
              wait: i * 90,
              builder: (context, t) => Container(
                width: size,
                height: size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color.lerp(ink.empty, ink.ink, t),
                ),
                child: Opacity(
                  opacity: t,
                  child: Transform.scale(
                    scale: 0.4 + 0.6 * t,
                    child: NamaaIcon(
                      PhosphorIconsLight.check,
                      size: size * 0.62,
                      color: ink.mark,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Up to three tasks, as many as the [room] has space for.
class WelcomeTasks extends StatelessWidget {
  const WelcomeTasks({
    super.key,
    required this.room,
    required this.width,
    required this.ink,
    required this.ticked,
    this.boxes,
    this.onTick,
  });

  final Size room;
  final double width;
  final WelcomeInk ink;
  final List<bool> ticked;

  /// The box of each task, for what flies out of it.
  final List<GlobalKey>? boxes;

  /// Null when the tasks are only a drawing.
  final ValueChanged<int>? onTick;

  static const _lengths = [0.72, 0.54, 0.64];

  @override
  Widget build(BuildContext context) {
    final h = room.height;
    final count = h <= 38 ? 1 : (h <= 65 ? 2 : 3);
    final box = h <= 65
        ? (h * 0.34).clamp(14.0, 22.0)
        : (h * 0.22).clamp(16.0, 24.0);
    return SizedBox(
      width: width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: (h * 0.13).clamp(6.0, 16.0),
        children: [
          for (var i = 0; i < count; i++)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: onTick == null ? null : () => onTick!(i),
              child: _task(i, box),
            ),
        ],
      ),
    );
  }

  Widget _task(int i, double box) {
    final on = ticked.elementAtOrNull(i) ?? false;
    final radius = BorderRadius.circular((room.height * 0.08).clamp(6.0, 8.0));
    final thick = (room.height * 0.07).clamp(6.0, 8.0);
    return Row(
      spacing: 10,
      children: [
        WelcomeTurn(
          key: boxes?[i],
          on: on,
          builder: (context, t) => Container(
            width: box,
            height: box,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: radius,
              color: ink.ink.withValues(alpha: ink.ink.a * math.min(1, t * 2)),
              border: Border.all(color: Color.lerp(ink.quiet, ink.ink, t)!),
            ),
            child: Opacity(
              opacity: math.min(1, t * 2),
              child: Transform.scale(
                scale: 0.4 + 0.6 * t,
                child: NamaaIcon(
                  PhosphorIconsLight.check,
                  size: box * 0.8,
                  color: ink.mark,
                ),
              ),
            ),
          ),
        ),
        Flexible(
          child: SizedBox(
            width: width * _lengths[i],
            height: thick,
            child: WelcomeTurn(
              on: on,
              ms: 480,
              builder: (context, t) =>
                  WelcomeBar(value: t, empty: ink.empty, full: ink.ink),
            ),
          ),
        ),
      ],
    );
  }
}

/// A line that fills from the start of the reading direction.
class WelcomeBar extends StatelessWidget {
  const WelcomeBar({
    super.key,
    required this.value,
    required this.empty,
    required this.full,
  });

  final double value;
  final Color empty;
  final Color full;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _BarPainter(
      value,
      empty,
      full,
      Directionality.of(context) == TextDirection.rtl,
    ),
    child: const SizedBox.expand(),
  );
}

class _BarPainter extends CustomPainter {
  const _BarPainter(this.value, this.empty, this.full, this.rtl);

  final double value;
  final Color empty;
  final Color full;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final all = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.height / 2),
    );
    canvas
      ..drawRRect(all, Paint()..color = empty)
      ..save()
      ..clipRRect(all);
    final width = size.width * value;
    if (width > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(rtl ? size.width - width : 0, 0, width, size.height),
          Radius.circular(size.height / 2),
        ),
        Paint()..color = full,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.value != value ||
      old.empty != empty ||
      old.full != full ||
      old.rtl != rtl;
}

/// The barbell inside its ring.
class WelcomeTraining extends StatelessWidget {
  const WelcomeTraining({
    super.key,
    required this.room,
    required this.live,
    required this.ink,
  });

  final Size room;
  final bool live;
  final WelcomeInk ink;

  @override
  Widget build(BuildContext context) {
    final size = math.min(room.width * 0.64, room.height * 0.94);
    return WelcomeTurn(
      on: live,
      ms: 1200,
      curve: NamaaMotion.easeMorph,
      builder: (context, t) => CustomPaint(
        painter: _RingPainter(ink, 0.15 + (0.72 - 0.15) * t),
        child: SizedBox.square(
          dimension: size,
          child: Center(
            child: NamaaIcon(
              WelcomePiece.training.icon,
              size: size * 0.46,
              color: ink.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.ink, this.value);

  final WelcomeInk ink;
  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 100;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8 * unit
      ..strokeCap = StrokeCap.round;
    final center = size.center(Offset.zero);
    canvas
      ..drawCircle(center, 42 * unit, line..color = ink.empty)
      ..drawArc(
        Rect.fromCircle(center: center, radius: 42 * unit),
        -math.pi / 2,
        2 * math.pi * value,
        false,
        line..color = ink.ink,
      );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.ink != ink || old.value != value;
}

/// The way of the sun over the mosque. The drawing is 100 wide.
class _SunPainter extends CustomPainter {
  const _SunPainter(this.ink, this.degrees);

  final WelcomeInk ink;
  final double degrees;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 100)
      ..translate(0, -24);
    const center = Offset(50, 72);
    // Points of 1 with 5 between them, along half a circle.
    const radius = 40.0, step = 6 / radius, dash = 1 / radius;
    final path = Paint()
      ..color = ink.quiet
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.5;
    for (var at = 0.0; at < math.pi; at += step) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        math.pi + at,
        math.min(dash, math.pi - at),
        false,
        path,
      );
    }
    canvas.drawLine(
      const Offset(4, 72),
      const Offset(96, 72),
      Paint()
        ..color = ink.empty
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2,
    );
    final turn = math.pi + degrees * math.pi / 180;
    canvas
      ..drawCircle(
        center + Offset(math.cos(turn), math.sin(turn)) * radius,
        6,
        Paint()..color = ink.ink,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_SunPainter old) =>
      old.ink != ink || old.degrees != degrees;
}

class _CalendarPainter extends CustomPainter {
  const _CalendarPainter(this.ink, this.live);

  final WelcomeInk ink;
  final double live;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 64);
    final line = Paint()
      ..color = ink.ink
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.6;
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(5, 9, 54, 50),
          const Radius.circular(10),
        ),
        line,
      )
      ..drawLine(const Offset(5, 24), const Offset(59, 24), line)
      ..drawLine(const Offset(20, 4), const Offset(20, 14), line)
      ..drawLine(const Offset(44, 4), const Offset(44, 14), line);
    for (final y in [35.0, 48.0]) {
      for (final x in [17.0, 32.0, 47.0]) {
        final today = x == 32 && y == 48;
        canvas.drawCircle(
          Offset(x, y),
          today ? 3 * (1 + 0.7 * live) : 3,
          Paint()
            ..color = today ? Color.lerp(ink.quiet, ink.ink, live)! : ink.quiet,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CalendarPainter old) =>
      old.ink != ink || old.live != live;
}

/// Three columns, and the card that goes to the last one.
class _BoardPainter extends CustomPainter {
  const _BoardPainter(this.ink, this.live);

  final WelcomeInk ink;
  final double live;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 76);
    void box(double x, double y, double w, double h, double r, Color color) =>
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, w, h),
            Radius.circular(r),
          ),
          Paint()..color = color,
        );
    for (final x in [1.0, 27.0, 53.0]) {
      box(x, 0, 22, 60, 6, ink.empty);
      box(x + 4, 4, 14, 13, 4, ink.quiet);
    }
    box(5 + 52 * live, 21, 14, 13, 4, ink.ink);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BoardPainter old) => old.ink != ink || old.live != live;
}

/// A person, by the first letter of the name. Namaa has no pictures of people.
class WelcomeAvatar extends StatelessWidget {
  const WelcomeAvatar(
    this.racer, {
    super.key,
    required this.size,
    required this.edge,
    this.letter,
  });

  final WelcomeRacer racer;

  /// Without the edge around it.
  final double size;
  final Color edge;

  /// The size of the letter. The word "me" is smaller.
  final double? letter;

  static const double edgeWidth = 2;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    final me = racer == WelcomeRacer.me;
    return Container(
      width: size + edgeWidth * 2,
      height: size + edgeWidth * 2,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: me ? colors.text : colors.softPress,
        border: Border.all(
          color: edge,
          width: edgeWidth,
          strokeAlign: BorderSide.strokeAlignInside,
        ),
      ),
      child: Text(
        racer.initial(NamaaStrings.of(context)),
        textScaler: TextScaler.noScaling,
        maxLines: 1,
        style: TextStyle(
          fontFamily: NamaaText.family,
          fontSize: letter ?? (me ? size * 0.38 : size * 0.44),
          height: 1,
          fontWeight: FontWeight.w500,
          leadingDistribution: TextLeadingDistribution.even,
          color: me ? colors.bg : colors.text,
        ),
      ),
    );
  }
}

/// The race to a goal: a lane for the user and for each friend, and the flag.
class WelcomeRace extends StatelessWidget {
  const WelcomeRace({
    super.key,
    required this.room,
    required this.state,
    required this.ink,
    required this.ran,
    this.flag,
  });

  final Size room;
  final WelcomeState state;
  final WelcomeInk ink;

  /// Grows with each step of the user.
  final int ran;
  final GlobalKey? flag;

  @override
  Widget build(BuildContext context) {
    final lane = (room.height * 0.31).clamp(18.0, 60.0);
    final avatar = room.height <= 118
        ? (room.height * 0.27).clamp(18.0, 36.0)
        : 36.0;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Stack(
      children: [
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 24, end: 76),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final racer in WelcomeRacer.values)
                  _lane(context, racer, lane, avatar),
              ],
            ),
          ),
        ),
        PositionedDirectional(
          end: 20,
          top: 0,
          bottom: 0,
          child: Center(
            child: _Waving(
              on: state.winner != null,
              child: Transform.flip(
                flipX: rtl,
                child: NamaaIcon(
                  PhosphorIconsLight.flagCheckered,
                  key: flag,
                  size: NamaaIconSize.lg,
                  color: ink.ink,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _lane(
    BuildContext context,
    WelcomeRacer racer,
    double height,
    double avatar,
  ) {
    final me = racer == WelcomeRacer.me;
    final runs = me || state.friends.contains(racer);
    return WelcomeTurn(
      on: runs,
      builder: (context, open) => SizedBox(
        height: height * open,
        child: Opacity(
          opacity: open,
          child: TweenAnimationBuilder(
            tween: Tween<double>(end: state.race[racer] ?? 0),
            duration: NamaaMotion.of(
              context,
              const Duration(milliseconds: 260),
            ),
            curve: Curves.easeOut,
            builder: (context, at, _) => LayoutBuilder(
              builder: (context, box) => Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    height: 8,
                    child: WelcomeBar(
                      value: at,
                      empty: ink.empty,
                      full: me ? ink.ink : ink.quiet,
                    ),
                  ),
                  PositionedDirectional(
                    start: at * (box.maxWidth - avatar - 4),
                    top: height * open / 2 - avatar / 2 - 2,
                    child: Transform.scale(
                      scale: open,
                      child: WelcomeTurn(
                        on: state.winner == racer,
                        builder: (context, won) => Transform.scale(
                          scale: 1 + 0.14 * won,
                          child: _Hop(
                            hops: me ? ran : 0,
                            child: WelcomeAvatar(
                              racer,
                              size: avatar,
                              edge: ink.surface,
                              letter: room.height > 118 ? (me ? 14 : 16) : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Jumps a little each time [hops] grows.
class _Hop extends StatefulWidget {
  const _Hop({required this.hops, required this.child});

  final int hops;
  final Widget child;

  @override
  State<_Hop> createState() => _HopState();
}

class _HopState extends State<_Hop> with SingleTickerProviderStateMixin {
  late final _jump = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
  );

  @override
  void didUpdateWidget(_Hop old) {
    super.didUpdateWidget(old);
    if (widget.hops > old.hops && !MediaQuery.disableAnimationsOf(context)) {
      _jump.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _jump.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _jump,
    child: widget.child,
    builder: (context, child) {
      final t = _jump.value;
      final up = t < 0.5
          ? Curves.easeOut.transform(t * 2)
          : 1 - Curves.easeOut.transform(t * 2 - 1);
      return Transform.translate(
        offset: Offset(0, -6 * up),
        child: Transform.scale(scale: 1 + 0.04 * up, child: child),
      );
    },
  );
}

/// The flag waves once when the race ends.
class _Waving extends StatefulWidget {
  const _Waving({required this.on, required this.child});

  final bool on;
  final Widget child;

  @override
  State<_Waving> createState() => _WavingState();
}

class _WavingState extends State<_Waving> with SingleTickerProviderStateMixin {
  late final _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 640),
  );
  static final _turn = TweenSequence<double>([
    TweenSequenceItem(tween: _leg(0, -14), weight: 30),
    TweenSequenceItem(tween: _leg(-14, 9), weight: 35),
    TweenSequenceItem(tween: _leg(9, 0), weight: 35),
  ]);

  static Animatable<double> _leg(double from, double to) => Tween(
    begin: from,
    end: to,
  ).chain(CurveTween(curve: NamaaMotion.easeEnter));

  @override
  void didUpdateWidget(_Waving old) {
    super.didUpdateWidget(old);
    if (widget.on && !old.on && !MediaQuery.disableAnimationsOf(context)) {
      _wave.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _wave,
    child: widget.child,
    builder: (context, child) => Transform.rotate(
      angle: _turn.evaluate(_wave) * math.pi / 180,
      child: child,
    ),
  );
}
