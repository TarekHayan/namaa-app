import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:namaa/app/theme/namaa_motion.dart';

/// Everything that scrolls. The content is drawn once and then only moves, and
/// the wheel of a mouse moves it smoothly.
class NamaaScroll extends StatefulWidget {
  const NamaaScroll({
    super.key,
    this.controller,
    this.padding,
    required this.child,
    this.lists = const [],
  });

  final NamaaScrollController? controller;

  /// Around [child].
  final EdgeInsetsGeometry? padding;
  final Widget child;

  /// Slivers below [child], for what can be long: only the part near the screen
  /// is built.
  final List<Widget> lists;

  @override
  State<NamaaScroll> createState() => _NamaaScrollState();
}

class _NamaaScrollState extends State<NamaaScroll> {
  NamaaScrollController? _own;

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller ?? (_own ??= NamaaScrollController());
    final child = RepaintBoundary(child: widget.child);
    if (widget.lists.isEmpty) {
      return SingleChildScrollView(
        controller: controller,
        padding: widget.padding,
        child: child,
      );
    }
    return CustomScrollView(
      controller: controller,
      slivers: [
        SliverPadding(
          padding: widget.padding ?? EdgeInsets.zero,
          sliver: SliverToBoxAdapter(child: child),
        ),
        ...widget.lists,
      ],
    );
  }
}

/// Flutter jumps by the whole step of a mouse wheel at once. This one glides
/// there.
class NamaaScrollController extends ScrollController {
  NamaaScrollController();

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _GlidingPosition(
    physics: physics,
    context: context,
    initialPixels: initialScrollOffset,
    keepScrollOffset: keepScrollOffset,
    oldPosition: oldPosition,
  );
}

class _GlidingPosition extends ScrollPositionWithSingleContext {
  _GlidingPosition({
    required super.physics,
    required super.context,
    super.initialPixels,
    super.keepScrollOffset,
    super.oldPosition,
  });

  bool get _still =>
      context.notificationContext
          ?.getInheritedWidgetOfExactType<MediaQuery>()
          ?.data
          .disableAnimations ??
      false;

  @override
  void pointerScroll(double delta) {
    if (delta == 0 || _still) {
      super.pointerScroll(delta);
      return;
    }
    final now = activity;
    // Steps that come before the last one is done add up.
    final from = now is _Glide ? now.to : pixels;
    final to = (from + delta).clamp(minScrollExtent, maxScrollExtent);
    if (to == from) return;
    updateUserScrollDirection(
      delta < 0 ? ScrollDirection.forward : ScrollDirection.reverse,
    );
    final way = SpringSimulation(
      NamaaMotion.wheel,
      pixels,
      to,
      now?.velocity ?? 0,
      tolerance: physics.toleranceFor(this),
    );
    now is _Glide
        ? now.aim(way, to)
        : beginActivity(_Glide(this, context.vsync, way, to));
  }
}

/// Goes to a place that can change on the way. A new activity for every step
/// of the wheel would stand still for its first frame.
class _Glide extends ScrollActivity {
  _Glide(super.delegate, TickerProvider vsync, this._way, this.to) {
    _ticker = vsync.createTicker(_tick)..start();
  }

  late final Ticker _ticker;
  Simulation _way;
  double to;
  Duration _now = Duration.zero;
  Duration _since = Duration.zero;

  double get _time =>
      (_now - _since).inMicroseconds / Duration.microsecondsPerSecond;

  void aim(Simulation way, double to) {
    _way = way;
    _since = _now;
    this.to = to;
  }

  void _tick(Duration now) {
    _now = now;
    final rests = _way.isDone(_time);
    if (delegate.setPixels(rests ? to : _way.x(_time)) != 0) {
      delegate.goIdle();
    } else if (rests) {
      delegate.goBallistic(0);
    }
  }

  @override
  double get velocity => _way.dx(_time);

  @override
  bool get isScrolling => true;

  /// A press works while the page still glides.
  @override
  bool get shouldIgnorePointer => false;

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}
