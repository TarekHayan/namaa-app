import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';

/// A filled shape with an optional edge. Its colors fade when they change, but
/// not with the theme: the new ones spread over the screen as they are.
///
/// Corners are capped at half the height, so a large radius makes a capsule.
/// The edge is drawn inside and takes no room, so a thicker one moves nothing.
class NamaaSurface extends ImplicitlyAnimatedWidget {
  const NamaaSurface({
    super.key,
    required this.child,
    this.color,
    this.line,
    this.lineWidth = NamaaLine.border,
    this.dashed = false,
    this.corners = const BorderRadius.all(Radius.circular(NamaaRadius.md)),
    this.fadesWithTheme = false,
    super.duration = NamaaMotion.fastEnter,
    super.curve = NamaaMotion.easeEnter,
  });

  final Widget child;
  final Color? color;
  final Color? line;
  final double lineWidth;

  /// The edge of something that is disabled.
  final bool dashed;
  final BorderRadiusGeometry corners;

  /// For the switch that changes the theme: it ends its own motion.
  final bool fadesWithTheme;

  @override
  AnimatedWidgetBaseState<NamaaSurface> createState() => _NamaaSurfaceState();
}

class _NamaaSurfaceState extends AnimatedWidgetBaseState<NamaaSurface> {
  ColorTween? _color;
  ColorTween? _line;
  Tween<double>? _width;
  Brightness? _brightness;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final brightness = Theme.of(context).brightness;
    if (_brightness != null &&
        _brightness != brightness &&
        !widget.fadesWithTheme) {
      controller.value = 1;
    }
    _brightness = brightness;
  }

  static Color _clear(Color? color) => color ?? const Color(0x00000000);

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    ColorTween color(dynamic v) => ColorTween(begin: v as Color);
    _color = visitor(_color, _clear(widget.color), color) as ColorTween?;
    _line = visitor(_line, _clear(widget.line), color) as ColorTween?;
    _width = visitor(
      _width,
      widget.lineWidth,
      (dynamic v) => Tween<double>(begin: v as double),
    ) as Tween<double>?;
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return CustomPaint(
      painter: _SurfacePainter(
        color: still ? _clear(widget.color) : _color!.evaluate(animation)!,
        line: still ? _clear(widget.line) : _line!.evaluate(animation)!,
        width: still ? widget.lineWidth : _width!.evaluate(animation),
        dashed: widget.dashed,
        corners: widget.corners.resolve(Directionality.of(context)),
      ),
      child: widget.child,
    );
  }
}

class _SurfacePainter extends CustomPainter {
  _SurfacePainter({
    required this.color,
    required this.line,
    required this.width,
    required this.dashed,
    required this.corners,
  });

  final Color color;
  final Color line;
  final double width;
  final bool dashed;
  final BorderRadius corners;

  static const double _dash = 4;
  static const double _gap = 3;

  @override
  void paint(Canvas canvas, Size size) {
    final box = corners.toRRect(Offset.zero & size).scaleRadii();
    if (color.a > 0) canvas.drawRRect(box, Paint()..color = color);
    if (line.a == 0) return;
    final paint = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    final edge = box.deflate(width / 2);
    if (!dashed) {
      canvas.drawRRect(edge, paint);
      return;
    }
    for (final part in (Path()..addRRect(edge)).computeMetrics()) {
      for (var at = 0.0; at < part.length; at += _dash + _gap) {
        canvas.drawPath(part.extractPath(at, at + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_SurfacePainter old) =>
      old.color != color ||
      old.line != line ||
      old.width != width ||
      old.dashed != dashed ||
      old.corners != corners;
}
