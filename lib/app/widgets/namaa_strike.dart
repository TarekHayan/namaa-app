import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';

/// Words that a line crosses, from their start, when they are done.
class NamaaStrike extends StatelessWidget {
  const NamaaStrike(
    this.text, {
    super.key,
    required this.done,
    required this.style,
  });

  final String text;
  final bool done;

  /// Its color turns secondary with the line.
  final TextStyle style;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: done ? 1 : 0),
    duration: NamaaMotion.of(context, NamaaMotion.morphEnter),
    curve: NamaaMotion.easeEnter,
    builder: (context, t, _) {
      final colors = NamaaColors.of(context);
      final now = DefaultTextStyle.of(context).style
          .merge(style)
          .copyWith(color: Color.lerp(style.color, colors.text2, t));
      return CustomPaint(
        foregroundPainter: t == 0
            ? null
            : _Line(
                text: text,
                style: now,
                t: t,
                direction: Directionality.of(context),
                scaler: MediaQuery.textScalerOf(context),
              ),
        child: Text(text, style: now),
      );
    },
  );
}

class _Line extends CustomPainter {
  _Line({
    required this.text,
    required this.style,
    required this.t,
    required this.direction,
    required this.scaler,
  });

  final String text;
  final TextStyle style;
  final double t;
  final TextDirection direction;
  final TextScaler scaler;

  /// Where the line crosses, from the top of a row of words.
  static const double _height = 0.56;

  @override
  void paint(Canvas canvas, Size size) {
    final words = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: direction,
      textScaler: scaler,
    )..layout(maxWidth: size.width);
    final rows = words.computeLineMetrics();
    words.dispose();
    final rtl = direction == TextDirection.rtl;
    // One row after the other, at the same speed.
    var left = rows.fold(0.0, (sum, row) => sum + row.width) * t;
    var top = 0.0;
    final paint = Paint()
      ..color = style.color!
      ..strokeWidth = NamaaLine.border;
    for (final row in rows) {
      if (left <= 0) break;
      final width = math.min(left, row.width);
      final start = rtl ? size.width : 0.0;
      final y = top + row.height * _height;
      canvas.drawLine(
        Offset(start, y),
        Offset(rtl ? start - width : width, y),
        paint,
      );
      left -= row.width;
      top += row.height;
    }
  }

  @override
  bool shouldRepaint(_Line old) =>
      old.t != t || old.text != text || old.style != style;
}
