import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/widgets/namaa_pressable.dart';

/// Underlined words that lead somewhere. It takes the size of the text around
/// it, or of [NamaaStyle.text], and [NamaaStyle.textColor] makes it quieter.
class NamaaLink extends StatelessWidget {
  const NamaaLink({
    super.key,
    required this.label,
    required this.onPressed,
    this.focusNode,
    this.style = const NamaaStyle(),
  });

  final String label;

  /// Null ignores presses and keeps the look, while a form is busy.
  final VoidCallback? onPressed;
  final FocusNode? focusNode;
  final NamaaStyle style;

  static const double _pressedOpacity = 0.6;

  /// Around the words on the computer.
  static const double _around = 6;

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final color = style.textColor ?? NamaaColors.of(context).text;
    final words = style.words(
      DefaultTextStyle.of(context).style
          .copyWith(fontWeight: FontWeight.w500, color: color),
    );
    return _Reach(
      around: mobile ? 0 : _around,
      atLeast: mobile ? NamaaMobile.touch : 0,
      child: NamaaPressable(
        onTap: onPressed,
        focusNode: focusNode,
        scale: 1,
        minTouch: false,
        builder: (context, state) => Opacity(
          opacity: state.pressed ? _pressedOpacity : 1,
          child: CustomPaint(
            foregroundPainter: _Underline(color),
            child: Text(label, style: words),
          ),
        ),
      ),
    );
  }
}

/// Lets the links inside it answer beyond the boxes that hold them, such as a
/// line of text that is lower than a finger.
class NamaaLinkReach extends SingleChildRenderObjectWidget {
  const NamaaLinkReach({super.key, super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderLinkReach();
}

class _RenderLinkReach extends RenderProxyBox {
  final links = <_RenderReach>{};

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    for (final link in links) {
      final toHere = link.getTransformTo(this);
      final toLink = Matrix4.tryInvert(toHere);
      if (toLink == null ||
          !link.area.contains(MatrixUtils.transformPoint(toLink, position)) ||
          // A link that is hidden, covered or locked stays so.
          !_reaches(
            link,
            MatrixUtils.transformPoint(toHere, link.size.center(Offset.zero)),
          )) {
        continue;
      }
      if (result.addWithPaintTransform(
        transform: toHere,
        position: position,
        hitTest: (result, position) => link.hitTest(result, position: position),
      )) {
        result.add(BoxHitTestEntry(this, position));
        return true;
      }
    }
    return super.hitTest(result, position: position);
  }

  bool _reaches(_RenderReach link, Offset middle) {
    final probe = BoxHitTestResult();
    super.hitTest(probe, position: middle);
    return probe.path.any((entry) => entry.target == link);
  }
}

/// A line 1px under the box of the words, which takes no room.
class _Underline extends CustomPainter {
  const _Underline(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Rect.fromLTWH(0, size.height + 1, size.width, NamaaLine.border),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_Underline old) => old.color != color;
}

/// Takes touches beyond the box of its child, without taking more room. It
/// cannot reach beyond the box of what holds it.
class _Reach extends SingleChildRenderObjectWidget {
  const _Reach({required this.around, required this.atLeast, super.child});

  final double around;

  /// The least width and height that answers.
  final double atLeast;

  @override
  _RenderReach createRenderObject(BuildContext context) =>
      _RenderReach(around, atLeast);

  @override
  void updateRenderObject(BuildContext context, _RenderReach reach) => reach
    ..around = around
    ..atLeast = atLeast;
}

class _RenderReach extends RenderProxyBox {
  _RenderReach(this.around, this.atLeast);

  double around;
  double atLeast;
  _RenderLinkReach? _wider;

  /// Where it answers, around its own box.
  Rect get area => Rect.fromCenter(
    center: size.center(Offset.zero),
    width: math.max(size.width + around * 2, atLeast),
    height: math.max(size.height + around * 2, atLeast),
  );

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    for (var above = parent; above != null; above = above.parent) {
      if (above is _RenderLinkReach) {
        _wider = above..links.add(this);
        return;
      }
    }
  }

  @override
  void detach() {
    _wider?.links.remove(this);
    _wider = null;
    super.detach();
  }

  /// A screen reader gets the same room as a finger.
  @override
  Rect get semanticBounds => atLeast > 0 ? area : super.semanticBounds;

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    if (atLeast == 0) return;
    config
      ..isSemanticBoundary = true
      ..isMergingSemanticsOfDescendants = true;
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!area.contains(position)) return false;
    // The child hears a touch beside it as one on its nearest edge.
    return super.hitTest(
      result,
      position: Offset(
        position.dx.clamp(0, math.max(0, size.width - 0.5)),
        position.dy.clamp(0, math.max(0, size.height - 0.5)),
      ),
    );
  }
}
