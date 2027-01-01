import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/core/onboarding/stretch_word.dart';

/// The motions around the big words. They belong to onboarding only.

/// Comes from 12 below into sight after [delay], again each time [turn] changes.
class Rise extends StatefulWidget {
  const Rise({
    super.key,
    required this.child,
    this.turn = 0,
    this.delay = Duration.zero,
    this.from = 12,
    this.duration = NamaaMotion.morphEnter,
  });

  final Widget child;
  final int turn;
  final Duration delay;
  final double from;
  final Duration duration;

  @override
  State<Rise> createState() => _RiseState();
}

class _RiseState extends State<Rise> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this);
  bool _began = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (!_began) {
      _play();
    }
    _began = true;
  }

  @override
  void didUpdateWidget(Rise old) {
    super.didUpdateWidget(old);
    if (old.turn != widget.turn && !MediaQuery.disableAnimationsOf(context)) {
      _play();
    }
  }

  void _play() {
    _controller
      ..duration = widget.delay + widget.duration
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) {
      final total = (widget.delay + widget.duration).inMicroseconds;
      final t = _controller.value == 1
          ? 1.0
          : Interval(
              widget.delay.inMicroseconds / total,
              1,
              curve: NamaaMotion.easeEnter,
            ).transform(_controller.value);
      return Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, widget.from * (1 - t)),
          child: child,
        ),
      );
    },
    child: widget.child,
  );
}

/// Shakes from side to side each time [plays] grows.
class Shake extends StatefulWidget {
  const Shake({
    super.key,
    required this.plays,
    required this.child,
    this.swings = const [-7, 5, -3],
    this.duration = const Duration(milliseconds: 420),
  });

  /// How far to each side it goes, one after the other.
  final List<double> swings;
  final Duration duration;

  final int plays;
  final Widget child;

  @override
  State<Shake> createState() => _ShakeState();
}

class _ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  late final Animatable<double> _way = () {
    final stops = [0.0, ...widget.swings, 0.0];
    return TweenSequence([
      for (var i = 0; i < stops.length - 1; i++)
        TweenSequenceItem(
          tween: Tween(
            begin: stops[i],
            end: stops[i + 1],
          ).chain(CurveTween(curve: Curves.easeInOut)),
          weight: i == 0
              ? 20
              : i == stops.length - 2
              ? 30
              : 25,
        ),
    ]);
  }();

  @override
  void didUpdateWidget(Shake old) {
    super.didUpdateWidget(old);
    if (widget.plays > old.plays && !MediaQuery.disableAnimationsOf(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) => Transform.translate(
      offset: Offset(
        _controller.isAnimating ? _way.evaluate(_controller) : 0,
        0,
      ),
      child: child,
    ),
    child: widget.child,
  );
}

/// A refused letter that jumps out of the end of the word, so it is clear that
/// the keyboard works. [at] is its middle, [direction] 1 to the right.
class FlyingLetter extends StatefulWidget {
  const FlyingLetter({
    super.key,
    required this.letter,
    required this.at,
    required this.direction,
    required this.size,
    required this.onDone,
  });

  static const duration = Duration(milliseconds: 640);

  final String letter;
  final Offset at;
  final double direction;
  final double size;
  final VoidCallback onDone;

  @override
  State<FlyingLetter> createState() => _FlyingLetterState();
}

class _FlyingLetterState extends State<FlyingLetter>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: FlyingLetter.duration,
  )..forward().whenComplete(widget.onDone);

  @override
  void initState() {
    super.initState();
    _controller;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned(
    left: widget.at.dx - widget.size,
    top: widget.at.dy - widget.size,
    width: widget.size * 2,
    height: widget.size * 2,
    child: IgnorePointer(
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final t = const Cubic(
              0.2,
              0.6,
              0.4,
              1,
            ).transform(_controller.value);
            final up = t < 0.4;
            final part = up
                ? t / 0.4
                : const Cubic(0.5, 0, 0.9, 0.5).transform((t - 0.4) / 0.6);
            final x = up ? 18 * part : 18 + 22 * part;
            final y = up ? -44 * part : -44 + 104 * part;
            final turn = up ? 20 * part : 20 + 60 * part;
            return Transform.translate(
              offset: Offset(widget.direction * x, y),
              child: Transform.rotate(
                angle: widget.direction * turn * math.pi / 180,
                child: Opacity(opacity: up ? 1 : 1 - part, child: child),
              ),
            );
          },
          child: Center(
            child: Text(
              widget.letter,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.visible,
              textScaler: TextScaler.noScaling,
              style: NamaaText.title1.copyWith(
                fontSize: widget.size,
                height: 1,
                color: NamaaColors.of(context).text,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Blinks a cursor: [builder] is given whether it shows now. With reduce
/// motion it always shows.
class Blinking extends StatefulWidget {
  const Blinking({super.key, required this.builder});

  static const _every = Duration(milliseconds: 530);

  final Widget Function(BuildContext context, ValueListenable<bool> shown)
  builder;

  @override
  State<Blinking> createState() => _BlinkingState();
}

class _BlinkingState extends State<Blinking> {
  final _shown = ValueNotifier(true);
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    _shown.value = true;
    _timer = MediaQuery.disableAnimationsOf(context)
        ? null
        : Timer.periodic(Blinking._every, (_) => _shown.value = !_shown.value);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _shown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _shown);
}

/// Our own cursor, after the end of a word, which it follows as it moves.
class WordCursor extends StatelessWidget {
  const WordCursor({
    super.key,
    required this.controller,
    required this.rightward,
    required this.gap,
  });

  final StretchController controller;

  /// After the word is to the right of it.
  final bool rightward;
  final double gap;

  @override
  Widget build(BuildContext context) => Blinking(
    builder: (context, shown) => IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: WordCursorPainter(
          controller,
          shown,
          color: NamaaColors.of(context).text,
          rightward: rightward,
          gap: gap,
        ),
      ),
    ),
  );
}

class WordCursorPainter extends CustomPainter {
  WordCursorPainter(
    this.controller,
    this.shown, {
    required this.color,
    required this.rightward,
    required this.gap,
  }) : super(repaint: Listenable.merge([controller, shown]));

  final StretchController controller;
  final ValueListenable<bool> shown;
  final Color color;
  final bool rightward;
  final double gap;

  /// 3 wide, and 86% of the size of the word high.
  Rect get box {
    final middle = controller.middle;
    final reach = controller.width / 2 + gap;
    return Rect.fromCenter(
      center: Offset(middle.dx + (rightward ? reach : -reach), middle.dy),
      width: 3,
      height: controller.size * 0.86,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (!shown.value) return;
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(2)),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(WordCursorPainter old) =>
      controller != old.controller ||
      color != old.color ||
      rightward != old.rightward ||
      gap != old.gap;
}
