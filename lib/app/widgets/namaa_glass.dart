import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_glass_tokens.dart';
import 'package:namaa/app/theme/namaa_text.dart';

/// What the user or the device can do without.
class NamaaEffects extends InheritedWidget {
  const NamaaEffects({
    super.key,
    this.solidGlass = false,
    this.haptics = true,
    required super.child,
  });

  /// Glass turns solid: a slow device, or a user who asked for less
  /// transparency.
  final bool solidGlass;

  /// False when the user turned the vibrations off.
  final bool haptics;

  @override
  bool updateShouldNotify(NamaaEffects old) =>
      old.solidGlass != solidGlass || old.haptics != haptics;
}

/// The surface of anything that floats above the content.
///
/// Children read `NamaaColors` as usual: on glass the secondary colors change
/// by themselves to stay readable.
class NamaaGlass extends StatelessWidget {
  const NamaaGlass({
    super.key,
    this.kind = NamaaGlassKind.panel,
    required this.radius,
    this.visible = true,
    this.reveal = kAlwaysCompleteAnimation,
    this.grown = kAlwaysDismissedAnimation,
    this.keepsContent = false,
    this.shared = false,
    required this.child,
  });

  final NamaaGlassKind kind;
  final double radius;

  /// When false the child stays in place with no surface behind it.
  final bool visible;

  /// Fades the glass and its content in. An [Opacity] around the glass would
  /// hide what is behind it, so the glass fades itself.
  final Animation<double> reveal;

  /// Turns a bar into a panel as it goes from 0 to 1.
  final Animation<double> grown;

  /// Only the glass follows [reveal]: the content always shows.
  final bool keepsContent;

  /// Takes what is behind it from the nearest [BackdropGroup], with the other
  /// pieces of the group. The device copies the whole screen for every piece
  /// that does not share, in every frame of a scroll. Pieces that share must
  /// not lie over each other, and nothing may be painted between them.
  final bool shared;
  final Widget child;

  static bool isSolid(BuildContext context) =>
      MediaQuery.highContrastOf(context) ||
      (context.dependOnInheritedWidgetOfExactType<NamaaEffects>()?.solidGlass ??
          false);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = NamaaColors.of(context);
    final solid = isSolid(context);
    final tokens = NamaaGlassTokens.of(context);
    final onGlass = visible && !solid ? colors.onGlass : colors;
    final content = Theme(
      data: theme.copyWith(extensions: [onGlass]),
      child: DefaultTextStyle(
        style: NamaaText.body.copyWith(color: colors.text),
        child: child,
      ),
    );
    final corners = BorderRadius.circular(radius);
    return AnimatedBuilder(
      animation: Listenable.merge([reveal, grown]),
      child: content,
      builder: (context, content) {
        final t = visible ? reveal.value.clamp(0.0, 1.0) : 0.0;
        final panel = kind == NamaaGlassKind.panel
            ? 1.0
            : grown.value.clamp(0.0, 1.0);
        return CustomPaint(
          painter: visible
              ? _ShadowPainter(
                  radius,
                  shadow: tokens.shadow,
                  edge: tokens.edge,
                  t: t,
                )
              : null,
          foregroundPainter: visible ? _RimPainter(radius, tokens, t) : null,
          child: ClipRRect(
            clipBehavior: visible ? Clip.antiAlias : Clip.none,
            borderRadius: corners,
            child: BackdropFilter(
              backdropGroupKey: shared
                  ? BackdropGroup.of(context)?.backdropKey
                  : null,
              enabled: visible && !solid && t > 0,
              filter: tokens.filter(kind, t: t, grown: panel),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: !visible
                      ? null
                      : solid
                      ? _faded(colors.window, t)
                      : _faded(tokens.bar, t * (1 - panel)),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: visible && !solid && panel > 0
                        ? tokens.panel.faded(t * panel)
                        : null,
                  ),
                  child: Opacity(
                    opacity: visible && !keepsContent ? t : 1,
                    child: content,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

Color _faded(Color color, double t) => color.withValues(alpha: color.a * t);

/// Multiplies the opacity of the whole gradient.
extension on LinearGradient {
  LinearGradient faded(double t) => t == 1
      ? this
      : LinearGradient(
          begin: begin,
          end: end,
          stops: stops,
          transform: transform,
          colors: [for (final color in colors) _faded(color, t)],
        );
}

/// A clear lens over the chosen thing, inside a bar or a wheel.
class NamaaLens extends StatelessWidget {
  const NamaaLens({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = NamaaGlassTokens.of(context);
    final colors = NamaaColors.of(context);
    final radius = BorderRadius.circular(NamaaRadius.md);
    if (NamaaGlass.isSolid(context)) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: colors.fill,
          borderRadius: radius,
          border: Border.all(color: colors.line),
        ),
      );
    }
    return CustomPaint(
      painter: _ShadowPainter(
        NamaaRadius.md,
        shadow: tokens.lensShadow,
        edge: tokens.lensEdge,
      ),
      foregroundPainter: _RimPainter(NamaaRadius.md, tokens, 1),
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: tokens.lens, borderRadius: radius),
      ),
    );
  }
}

/// Draws the shadow outside the glass only, so the glass stays clear.
class _ShadowPainter extends CustomPainter {
  _ShadowPainter(
    this.radius, {
    required this.shadow,
    required this.edge,
    this.t = 1,
  });

  final double radius;
  final BoxShadow shadow;
  final Color edge;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final box = _shape(size, radius);
    canvas
      ..save()
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect((Offset.zero & size).inflate(80))
          ..addRRect(box),
      )
      ..drawRRect(
        box.shift(shadow.offset),
        Paint()
          ..color = _faded(shadow.color, t)
          ..maskFilter = ui.MaskFilter.blur(BlurStyle.normal, shadow.blurSigma),
      )
      ..drawRRect(box.inflate(1), Paint()..color = _faded(edge, t))
      ..restore();
  }

  @override
  bool shouldRepaint(_ShadowPainter old) =>
      old.radius != radius ||
      old.shadow != shadow ||
      old.edge != edge ||
      old.t != t;
}

/// The light that runs along the inside of the edge.
class _RimPainter extends CustomPainter {
  _RimPainter(this.radius, this.tokens, this.t);

  final double radius;
  final NamaaGlassTokens tokens;
  final double t;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRRect(
    _shape(size, radius).deflate(0.5),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..shader = tokens.rim.faded(t).createShader(Offset.zero & size),
  );

  @override
  bool shouldRepaint(_RimPainter old) =>
      old.radius != radius || old.tokens != tokens || old.t != t;
}

RRect _shape(Size size, double radius) => RRect.fromRectAndRadius(
  Offset.zero & size,
  Radius.circular(radius.clamp(0, size.shortestSide / 2)),
);
