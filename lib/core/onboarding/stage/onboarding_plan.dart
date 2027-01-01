import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Between the two names on a line, as a share of their size.
const double namesGap = 0.34;

/// The main button of the computer, and of large text. Their corners are half
/// of their height.
const double computerButtonWidth = 240,
    computerButtonHeight = 60,
    largeButtonHeight = 88;

/// Of one of the two words, at size 1.
typedef WordMeasure = ({double natural, bool stretches});

/// Where a big word ends up. It begins at [start] and sits on [baseline]; with
/// [width] as its room and [size] as its biggest size.
typedef WordPlace = ({
  double start,
  double width,
  double size,
  double baseline,
});

/// The heights of the small words, which grow with the text size of the user.
typedef StepHeights = ({
  double question,
  double firstLabel,
  double familyLabel,
  double button,
  double foot,
});

/// The places and sizes of the steps in one window, as approved in the design.
/// These are numbers only, in the coordinates of the page.
@immutable
class OnboardingPlan {
  const OnboardingPlan._({
    required this.mobile,
    required this.keyboard,
    required this.large,
    required this.small,
    required this.rtl,
    required this.width,
    required this.visible,
    required this.height,
    required this.side,
    required this.question,
    required this.firstLine,
    required this.familyLine,
    required this.firstLabel,
    required this.familyLabel,
    required this.button,
    required this.foot,
    required this.first,
    required this.family,
    required this.back,
    required this.namePlace,
    required this.nextQuestion,
    required this.smallSize,
  });

  /// The design of the phone. [safe] is the padding of the system, [keyboard]
  /// the height of the keyboard.
  factory OnboardingPlan.mobile({
    required Size size,
    required EdgeInsets safe,
    required double keyboard,
    required bool rtl,
    required bool large,
    required (WordMeasure, WordMeasure) words,
    StepHeights? heights,
  }) {
    final open = keyboard > 0;
    final h = heights ?? defaultHeights(mobile: true, small: false);
    const side = 24.0;
    final top = open
        ? math.max(64.0, safe.top + 56)
        : math.max(72.0, safe.top + 64);
    final bottom = math.max(12.0, safe.bottom);
    final visible = size.height - keyboard;
    final available = open
        ? visible - (top - 64)
        : visible - (top - 72) - (bottom - 12);
    final least = large
        ? 108.0
        : open
        ? 56.0
        : 64.0;
    final lh = ((available - (open ? 216 : 306)) / 2).clamp(
      least,
      math.max<double>(least, 148.0),
    );
    final between = open ? 4.0 : 12.0;
    final block = h.firstLabel + lh + between + h.familyLabel + lh;
    final wide = size.width - side * 2;
    final question = Rect.fromLTWH(side, top, wide, h.question);
    // The keyboard takes the question and the way out.
    final double blockTop, buttonTop;
    var footTop = 0.0;
    var height = visible;
    if (open) {
      blockTop = top;
      buttonTop = blockTop + block + 24;
      height = math.max(visible, buttonTop + h.button + 12);
    } else {
      final resting = visible - bottom - h.foot - h.button - 24;
      final free = resting - question.bottom - block;
      blockTop = question.bottom + math.max(0.0, free / 2);
      final needed = blockTop + block + 24 + h.button + h.foot + bottom;
      height = math.max(visible, needed);
      footTop = height - bottom - h.foot;
      buttonTop = footTop - h.button;
    }
    final firstLine = Rect.fromLTWH(side, blockTop + h.firstLabel, wide, lh);
    final familyLine = Rect.fromLTWH(
      side,
      firstLine.bottom + between + h.familyLabel,
      wide,
      lh,
    );
    final max = lh / 1.16;
    final start = rtl ? size.width - side - 8 : side + 8;
    WordPlace place(Rect line) => (
      start: start,
      width: size.width - 68,
      size: max,
      baseline: line.center.dy + max * 0.25,
    );
    final namePlace = Rect.fromLTWH(
      side,
      math.max(72, safe.top + 64),
      wide,
      48,
    );
    return OnboardingPlan._(
      mobile: true,
      keyboard: open,
      large: large,
      small: false,
      rtl: rtl,
      width: size.width,
      visible: visible,
      height: height,
      side: side,
      question: question,
      firstLine: firstLine,
      familyLine: familyLine,
      firstLabel: Rect.fromLTWH(
        side,
        firstLine.top - h.firstLabel,
        wide,
        h.firstLabel,
      ),
      familyLabel: Rect.fromLTWH(
        side,
        familyLine.top - h.familyLabel,
        wide,
        h.familyLabel,
      ),
      button: Rect.fromLTWH(side, buttonTop, wide, h.button),
      foot: Rect.fromLTWH(side, footTop, wide, h.foot),
      first: place(firstLine),
      family: place(familyLine),
      back: Rect.fromLTWH(
        rtl ? size.width - 16 - 56 : 16,
        math.max(8, safe.top),
        56,
        56,
      ),
      namePlace: namePlace,
      nextQuestion: namePlace.bottom,
      smallSize: 38,
    );
  }

  /// The design of the computer: the whole name on one line.
  factory OnboardingPlan.desktop({
    required Size size,
    required bool rtl,
    required bool large,
    required (WordMeasure, WordMeasure) words,
    bool macButtons = false,
    StepHeights? heights,
  }) {
    final small = size.height <= 660 || size.width <= 1000;
    final h = heights ?? defaultHeights(mobile: false, small: small);
    final top = small ? 60.0 : 72.0;
    final side = small ? 40.0 : 56.0;
    final bottom = small ? 28.0 : 40.0;
    final wide = size.width - side * 2;
    // Large text takes its room out of the lines of a short window.
    final lh =
        (size.height * 0.31).clamp(130.0, 300.0) *
        (large && size.height < 760 ? 0.8 : 1);
    final question = Rect.fromLTWH(side, top, wide, h.question);
    // With large text the names are above the lines, and the way out is under
    // the button.
    final labels = math.max(h.firstLabel, h.familyLabel);
    final below = large ? 8 + h.foot : 0.0;
    final resting = size.height - bottom - below - h.button;
    final block = large ? labels + lh : lh;
    final blockTop = math.max(
      question.bottom,
      (question.bottom + resting - block) / 2,
    );
    final lineTop = large ? blockTop + labels : blockTop;
    final height = math.max(
      size.height,
      blockTop + block + 16 + h.button + below + bottom,
    );
    final buttonTop = height - bottom - below - h.button;

    final (one, two) = words;
    final most = lh / 1.2;
    final both = one.natural + two.natural + namesGap;
    final stretching = (one.stretches ? 1 : 0) + (two.stretches ? 1 : 0);
    final f = math.min(most * (stretching > 0 ? 1 : 1.12), wide / both);
    final left = math.max(0.0, wide - f * both);
    double widthOf(WordMeasure word) =>
        f * word.natural + (word.stretches ? left / stretching : 0);
    final w1 = widthOf(one), w2 = widthOf(two);
    final line = Rect.fromLTWH(side, lineTop, wide, lh);
    final baseline = line.center.dy + most * 0.25;
    final direction = rtl ? -1 : 1;
    final start = rtl ? size.width - side : side;
    // From the start of the line.
    Rect field(double from, double width) => Rect.fromLTWH(
      rtl ? size.width - side - from - width : side + from,
      line.top,
      width,
      lh,
    );
    final second = w1 + f * namesGap;
    final firstLine = field(0, w1 + f * namesGap / 2);
    final familyLine = field(second, math.max(w2, wide - second));
    Rect label(Rect of, double height) => Rect.fromLTWH(
      of.left,
      large ? of.top - height : of.bottom + 4,
      of.width,
      height,
    );
    final namePlace = Rect.fromLTWH(side, top, wide, small ? 60 : 72);
    return OnboardingPlan._(
      mobile: false,
      keyboard: false,
      large: large,
      small: small,
      rtl: rtl,
      width: size.width,
      visible: size.height,
      height: height,
      side: side,
      question: question,
      firstLine: firstLine,
      familyLine: familyLine,
      firstLabel: label(firstLine, h.firstLabel),
      familyLabel: label(familyLine, h.familyLabel),
      // At the end of the line.
      button: Rect.fromLTWH(
        rtl ? side : size.width - side - computerButtonWidth,
        buttonTop,
        computerButtonWidth,
        h.button,
      ),
      foot: Rect.fromLTWH(
        side,
        large ? buttonTop + h.button + 8 : height - (small ? 34 : 46) - h.foot,
        wide,
        h.foot,
      ),
      first: (start: start, width: w1, size: f, baseline: baseline),
      family: (
        start: start + direction * second,
        width: w2,
        size: f,
        baseline: baseline,
      ),
      back: Rect.fromLTWH(
        rtl
            ? size.width - 24 - 44
            : macButtons
            ? 88
            : 24,
        8,
        44,
        44,
      ),
      namePlace: namePlace,
      nextQuestion: namePlace.bottom + 2,
      smallSize: 56,
    );
  }

  /// The heights at the text size of the design.
  static StepHeights defaultHeights({
    required bool mobile,
    required bool small,
  }) => (
    question: mobile
        ? 40
        : small
        ? 48
        : 58,
    firstLabel: mobile ? 22 : 24,
    familyLabel: mobile ? 22 : 24,
    button: mobile ? 56 : computerButtonHeight,
    foot: 48,
  );

  final bool mobile, keyboard, large, small, rtl;
  final double width;

  /// The height over the keyboard, and of the whole step, which scrolls when it
  /// is higher.
  final double visible, height;

  /// The margin at the sides.
  final double side;

  final Rect question, firstLine, familyLine, firstLabel, familyLabel;

  /// The main button and the line with the way out.
  final Rect button, foot;
  final WordPlace first, family;

  /// The steps after the names.
  final Rect back, namePlace;
  final double nextQuestion, smallSize;

  /// The first name in its small place: its middle and its size.
  ({Offset middle, double width, double size}) smallName(WordMeasure word) {
    final room = width - 120;
    final wide = math.min(word.natural * smallSize, room);
    final size = word.natural > 0 ? wide / word.natural : smallSize;
    return (
      middle: Offset(
        mobile
            ? width / 2
            : rtl
            ? namePlace.right - wide / 2
            : namePlace.left + wide / 2,
        namePlace.center.dy,
      ),
      width: wide,
      size: size,
    );
  }
}
