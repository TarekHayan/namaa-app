import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:namaa/core/onboarding/stage/onboarding_plan.dart';
import 'package:namaa/core/onboarding/stretch_shape.dart';

/// The end of the steps in a window of [size]: the first name fills it, and
/// the greeting sits over it. [grow] is how much a name that cannot stretch
/// grows.
@immutable
class EndingPlan {
  factory EndingPlan({
    required Size size,
    required bool mobile,
    required bool rtl,
    required WordMeasure word,
    required double grow,
  }) {
    final room = size.width - (mobile ? 48 : 112);
    final most = math.min(mobile ? 140.0 : 230.0, size.height * 0.3);
    final fit = fitWord(
      natural: word.natural,
      stretches: word.stretches,
      room: room,
      maxSize: most,
      grow: grow,
    );
    // On the computer a name that does not stretch begins with the line.
    final x = mobile || word.stretches
        ? size.width / 2
        : rtl
        ? size.width - 56 - fit.width / 2
        : 56 + fit.width / 2;
    final line = mobile ? 42.0 : 58.0;
    final above = (fit.size * 0.72 + (mobile ? 44 : 62)).roundToDouble();
    return EndingPlan._(
      name: (middle: Offset(x, size.height / 2 + 8), width: room, size: most),
      greeting: Rect.fromLTWH(
        mobile ? 24 : 56,
        size.height / 2 - above,
        size.width - (mobile ? 48 : 112),
        line,
      ),
    );
  }

  const EndingPlan._({required this.name, required this.greeting});

  /// The middle of the name, its room and its biggest size.
  final ({Offset middle, double width, double size}) name;

  /// The line of the greeting at the text size of the design. Larger text
  /// grows upwards.
  final Rect greeting;
}
