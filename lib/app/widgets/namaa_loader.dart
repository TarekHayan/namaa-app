import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/identity_tokens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:namaa/app/widgets/namaa_mark_shapes.dart';

enum NamaaLoaderMode {
  /// Grows, fades out and starts again until it is removed.
  loop,

  /// Grows once and rests on the complete mark.
  once,
}

/// Keeps the place of [child], a loader inside a screen, and shows it only when
/// the wait is long enough to need one.
class NamaaLongWait extends StatefulWidget {
  const NamaaLongWait({super.key, required this.child});

  final Widget child;

  @override
  State<NamaaLongWait> createState() => _NamaaLongWaitState();
}

class _NamaaLongWaitState extends State<NamaaLongWait> {
  bool _long = false;
  late final Timer _timer = Timer(
    IdentityMotion.worthShowing,
    () => setState(() => _long = true),
  );

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TickerMode(
    // The plant grows from its start when it shows.
    enabled: _long,
    child: AnimatedOpacity(
      opacity: _long ? 1 : 0,
      duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
      child: widget.child,
    ),
  );
}

/// The Namaa mark growing: the stem rises, then each leaf opens.
class NamaaLoader extends StatefulWidget {
  const NamaaLoader({
    super.key,
    this.size = IdentitySizes.launch,
    this.mode = NamaaLoaderMode.loop,
    this.color,
    this.onCompleted,
  });

  final double size;
  final NamaaLoaderMode mode;

  /// One color for the whole mark, for use inside a button. The upper leaves
  /// are the same color, fainter. Without it the mark has its own colors.
  final Color? color;

  /// Called when the mark is complete in [NamaaLoaderMode.once].
  final VoidCallback? onCompleted;

  @override
  State<NamaaLoader> createState() => _NamaaLoaderState();
}

class _NamaaLoaderState extends State<NamaaLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: IdentityMotion.cycle,
  )..addStatusListener(_onStatus);

  bool? _still;
  bool _completed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (still == _still) return;
    _still = still;
    _start();
  }

  @override
  void didUpdateWidget(NamaaLoader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mode != widget.mode) {
      _completed = false;
      _start();
    }
  }

  void _start() {
    if (_still!) {
      _controller.stop();
      if (widget.mode == NamaaLoaderMode.once) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _complete());
      }
    } else if (widget.mode == NamaaLoaderMode.loop) {
      _controller.repeat();
    } else if (!_completed) {
      _controller.forward(from: 0);
    }
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) _complete();
  }

  void _complete() {
    if (!mounted || _completed || widget.mode != NamaaLoaderMode.once) return;
    _completed = true;
    widget.onCompleted?.call();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = IdentityColors.of(context);
    return Semantics(
      label: NamaaStrings.of(context).loading,
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: NamaaMarkPainter(
            animation: _controller,
            still: _still!,
            fades: widget.mode == NamaaLoaderMode.loop,
            upper:
                widget.color?.withValues(
                  alpha: widget.color!.a * IdentityColors.upperOpacity,
                ) ??
                colors.markUpper,
            lower: widget.color ?? colors.markLower,
          ),
        ),
      ),
    );
  }
}

/// Draws the Namaa mark at one moment of its growth.
class NamaaMarkPainter extends CustomPainter {
  NamaaMarkPainter({
    required this.animation,
    required this.still,
    required this.fades,
    required this.upper,
    required this.lower,
    this.turns,
  }) : super(repaint: Listenable.merge([animation, ?turns]));

  final ValueListenable<double> animation;
  final bool still;
  final bool fades;
  final Color upper;
  final Color lower;

  /// How far each leaf is turned, in degrees, in a mark that is alive. Its
  /// parts are never joined.
  final ValueListenable<({double small, double big})>? turns;

  static const double _designSize = 200;

  /// From here the lower parts are drawn as one shape, so no seam shows
  /// between the stem and the leaves.
  static const double _joinAt = 0.55;

  static final Path _smallUpper = _path(NamaaMarkShapes.smallLeafUpper);
  static final Path _smallLower = _path(NamaaMarkShapes.smallLeafLower);
  static final Path _bigUpper = _path(NamaaMarkShapes.bigLeafUpper);
  static final Path _bigLower = _path(NamaaMarkShapes.bigLeafLower);
  static final Path _stem = _path(NamaaMarkShapes.stem);
  static final Path _joined = _path(NamaaMarkShapes.joinedLower);

  static Path _path(List<List<double>> contours) {
    final path = Path();
    for (final points in contours) {
      path.moveTo(points[0], points[1]);
      for (var i = 2; i < points.length; i += 2) {
        path.lineTo(points[i], points[i + 1]);
      }
      path.close();
    }
    return path;
  }

  static double _segment(double t, double begin, double end) => IdentityMotion
      .grow
      .transform(((t - begin) / (end - begin)).clamp(0.0, 1.0));

  @override
  void paint(Canvas canvas, Size size) {
    final t = still ? 0.8 : animation.value;
    final opacity = fades && !still
        ? 1 - ((t - 0.86) / 0.10).clamp(0.0, 1.0)
        : 1.0;
    if (opacity == 0) return;

    if (opacity < 1) {
      canvas.saveLayer(
        Offset.zero & size,
        Paint()..color = Color.fromRGBO(0, 0, 0, opacity),
      );
    } else {
      canvas.save();
    }
    canvas
      ..scale(size.width / _designSize)
      ..translate(-26.332, -28.882)
      ..scale(1.18687);

    final turns = this.turns?.value;
    final joined = turns == null && t >= _joinAt;
    final lowerPaint = Paint()..color = lower;

    void leaf(
      Path upperPath,
      Path lowerPath,
      double grown,
      double degrees,
      double turn,
      Offset origin,
    ) {
      if (grown == 0) return;
      canvas
        ..save()
        ..translate(origin.dx, origin.dy)
        ..rotate((degrees * (1 - grown) + turn) * math.pi / 180)
        ..scale(grown)
        ..translate(-origin.dx, -origin.dy)
        ..drawPath(upperPath, Paint()..color = upper)
        ..drawPath(
          upperPath,
          Paint()
            ..color = upper
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.7,
        );
      if (!joined) canvas.drawPath(lowerPath, lowerPaint);
      canvas.restore();
    }

    leaf(
      _smallUpper,
      _smallLower,
      _segment(t, 0.14, 0.52),
      38,
      turns?.small ?? 0,
      const Offset(97, 133),
    );
    leaf(
      _bigUpper,
      _bigLower,
      _segment(t, 0.22, 0.64),
      -30,
      turns?.big ?? 0,
      const Offset(104, 114),
    );

    if (joined) {
      canvas.drawPath(_joined, lowerPaint);
    } else {
      canvas
        ..save()
        ..translate(0, 180)
        ..scale(1, _segment(t, 0, 0.30))
        ..translate(0, -180)
        ..drawPath(_stem, lowerPaint)
        ..restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(NamaaMarkPainter old) =>
      old.still != still ||
      old.fades != fades ||
      old.upper != upper ||
      old.lower != lower ||
      old.turns != turns;
}
