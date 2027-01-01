import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:namaa/core/onboarding/logic/birth_date_rule.dart';
import 'package:namaa/core/onboarding/stage/onboarding_plan.dart';

/// The heights of the small words of the date, which grow with the text size of
/// the user.
typedef BirthHeights = ({
  double question,
  double label,
  double helper,
  double button,
});

/// The places of the last step in one window. These are numbers only, in the
/// coordinates of the page.
@immutable
class BirthPlan {
  const BirthPlan._({
    required this.page,
    required this.questionTop,
    required this.digit,
    required this.boxes,
    required this.labels,
    required this.helper,
    required this.button,
    required this.height,
  });

  /// [safeBottom] is what the system takes at the bottom of a phone, and [news]
  /// the room that a message over its button takes from the date.
  factory BirthPlan(
    OnboardingPlan page, {
    required BirthHeights heights,
    double safeBottom = 0,
    double news = 0,
  }) {
    final mobile = page.mobile;
    final side = page.side;
    final wide = page.width - side * 2;
    final digit = mobile
        ? math.min(64.0, (page.width - 80) / 4.95)
        : math.min((page.width - 96) * 0.128, page.visible * 0.25);
    final boxHeight = digit * 1.24;
    final gap = mobile ? 16.0 : 36.0;
    final List<double> widths;
    if (mobile) {
      final one = (wide - gap * 2) / 3.95;
      widths = [one, one, one * 1.95];
    } else {
      final day = digit * 1.4, year = digit * 2.65;
      widths = [day, wide - day - year - gap * 2, year];
    }
    final questionTop = page.keyboard ? page.question.top : page.nextQuestion;
    final questionBottom = questionTop + heights.question;
    final bottom = mobile
        ? (page.keyboard ? 12.0 : math.max(12.0, safeBottom))
        : page.small
        ? 28.0
        : 40.0;
    var buttonTop = page.visible - bottom - heights.button;
    const labelGap = 8.0;
    final helperGap = page.keyboard
        ? 4.0
        : mobile
        ? 20.0
        : 12.0;
    final block =
        boxHeight + labelGap + heights.label + helperGap + heights.helper;
    final space = buttonTop - (mobile ? 24 + news : 0) - questionBottom;
    final top = questionBottom + math.max(0.0, (space - block) / 2);
    buttonTop = math.max(buttonTop, top + block + (mobile ? 24 + news : 16));
    final height = math.max(page.visible, buttonTop + heights.button + bottom);

    final boxes = <DateBox, Rect>{};
    final labels = <DateBox, Rect>{};
    var from = 0.0;
    for (final box in DateBox.values) {
      final width = widths[box.index];
      final left = page.rtl ? page.width - side - from - width : side + from;
      boxes[box] = Rect.fromLTWH(left, top, width, boxHeight);
      labels[box] = Rect.fromLTWH(
        left,
        top + boxHeight + labelGap,
        width,
        heights.label,
      );
      from += width + gap;
    }
    return BirthPlan._(
      page: page,
      questionTop: questionTop,
      digit: digit,
      boxes: boxes,
      labels: labels,
      helper: Rect.fromLTWH(
        side,
        top + boxHeight + labelGap + heights.label + helperGap,
        wide,
        heights.helper,
      ),
      // At the end of the line on the computer.
      button: mobile
          ? Rect.fromLTWH(side, buttonTop, wide, heights.button)
          : Rect.fromLTWH(
              page.rtl ? side : page.width - side - computerButtonWidth,
              buttonTop,
              computerButtonWidth,
              heights.button,
            ),
      height: height,
    );
  }

  final OnboardingPlan page;
  final double questionTop;

  /// The size of the big digits.
  final double digit;
  final Map<DateBox, Rect> boxes, labels;

  /// The line under the date, and the main button.
  final Rect helper, button;

  /// Of the whole step, which scrolls when it is higher than the window.
  final double height;
}
