import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_motion.dart';

/// Spreads new colors from a corner of the screen over the old ones.
///
/// Put it in the `builder` of the app, and turn off the app's own theme
/// animation so the new colors are ready at once.
class NamaaThemeChange extends StatefulWidget {
  const NamaaThemeChange({super.key, required this.child});

  final Widget child;

  /// Runs [change], and spreads its colors from the corner that is nearest to
  /// the widget of [context].
  static void run(BuildContext context, VoidCallback change) {
    final state = context.findAncestorStateOfType<_NamaaThemeChangeState>();
    final box = context.findRenderObject() as RenderBox?;
    state?._hold(from: box?.localToGlobal(box.size.center(Offset.zero)));
    change();
  }

  @override
  State<NamaaThemeChange> createState() => _NamaaThemeChangeState();
}

class _NamaaThemeChangeState extends State<NamaaThemeChange>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final GlobalKey _screen = GlobalKey();
  late final AnimationController _spread =
      AnimationController(vsync: this, duration: NamaaMotion.calmEnter)
        ..addStatusListener((status) {
          if (status.isCompleted) _drop();
        });
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _spread,
    curve: NamaaMotion.easeSpread,
  );

  /// The old colors.
  ui.Image? _old;
  Alignment _corner = Alignment.topRight;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _curve.dispose();
    _spread.dispose();
    _old?.dispose();
    super.dispose();
  }

  void _drop() {
    if (_old == null) return;
    setState(() {
      _old!.dispose();
      _old = null;
    });
  }

  /// The device changed its colors. It comes before the app builds again.
  @override
  void didChangePlatformBrightness() => _hold();

  void _hold({Offset? from}) {
    if (!mounted || MediaQuery.disableAnimationsOf(context)) return;
    final boundary = _screen.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary || !boundary.hasSize) return;
    final size = boundary.size;
    if (size.isEmpty) return;
    final before = Theme.of(context).brightness;
    final image = boundary.toImageSync(
      pixelRatio: MediaQuery.devicePixelRatioOf(context),
    );
    setState(() {
      _old?.dispose();
      _old = image;
      _corner = from == null
          ? Alignment.topRight
          : Alignment(
              from.dx < size.width / 2 ? -1 : 1,
              from.dy < size.height / 2 ? -1 : 1,
            );
    });
    _spread.value = 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _old == null) return;
      // The app may have a theme of its own that the device does not change.
      Theme.of(context).brightness == before ? _drop() : _spread.forward();
    });
  }

  @override
  Widget build(BuildContext context) => Stack(
    textDirection: TextDirection.ltr,
    fit: StackFit.expand,
    children: [
      RepaintBoundary(key: _screen, child: widget.child),
      if (_old != null)
        IgnorePointer(
          child: CustomPaint(painter: _OldColors(_old!, _corner, _curve)),
        ),
    ],
  );
}

class _OldColors extends CustomPainter {
  _OldColors(this.image, this.corner, this.spread) : super(repaint: spread);

  final ui.Image image;
  final Alignment corner;
  final Animation<double> spread;

  @override
  void paint(Canvas canvas, Size size) {
    final screen = Offset.zero & size;
    final diagonal = (size.bottomRight(Offset.zero)).distance;
    canvas
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(screen)
          ..addOval(
            Rect.fromCircle(
              center: corner.alongSize(size),
              radius: diagonal * spread.value,
            ),
          ),
      )
      ..drawImageRect(
        image,
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
        screen,
        Paint(),
      );
  }

  @override
  bool shouldRepaint(_OldColors old) =>
      old.image != image || old.corner != corner;
}
