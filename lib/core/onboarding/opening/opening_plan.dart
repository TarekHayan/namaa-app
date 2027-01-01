import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:namaa/core/onboarding/stage/onboarding_plan.dart';

/// Where one of the three words of the opening is.
typedef OpeningWord = ({Offset middle, double width, double size});

/// Between the words, as a share of their size.
const double _gap = 0.3;

/// The three words, as approved: over each other on the phone, one line across
/// the window on the computer. Once [opened] the second one stretches to the end
/// of its line. A language that cannot stretch grows the third one instead.
List<OpeningWord> openingWords({
  required Size size,
  required bool mobile,
  required bool rtl,
  required List<WordMeasure> words,
  required bool opened,
}) {
  final [a, b, c] = words;
  final you = !b.stretches;
  final way = rtl ? -1.0 : 1.0;
  if (!mobile) {
    final wide = size.width - 112;
    final all = a.natural + b.natural + c.natural + 2 * _gap;
    final f = math.min(size.height * 0.25, wide * (you ? 0.62 : 0.72) / all);
    final last = you && opened
        ? math.min(
            size.height * 0.46,
            (wide - f * (a.natural + b.natural + 2 * _gap)) / c.natural,
          )
        : f;
    final left = !you && opened ? math.max(0.0, wide - f * all) : 0.0;
    final line =
        f * (a.natural + b.natural + 2 * _gap) + last * c.natural + left;
    var x = size.width / 2 - way * line / 2;
    return [
      for (final (word, extra, z) in [
        (a, 0.0, f),
        (b, left, f),
        (c, 0.0, last),
      ])
        () {
          final width = word.natural * z + extra;
          final placed = (
            middle: Offset(
              x + way * width / 2,
              size.height / 2 + (last - f) * 0.12 + (f - z) * 0.25,
            ),
            width: width,
            size: z,
          );
          x += way * (width + _gap * f);
          return placed;
        }(),
    ];
  }
  final wide = size.width - 56;
  final widest = words.map((word) => word.natural).reduce(math.max);
  final f = math.min(112.0, math.min(wide * 0.68 / widest, size.height * 0.15));
  final last = you && opened
      ? math.min(wide / c.natural, size.height * 0.26)
      : f;
  final line = f * 1.32;
  final y = size.height / 2 - 10 - (last - f) * 0.42;
  final start = rtl ? size.width - 28 : 28.0;
  return [
    for (final (word, turn, z) in [(a, -1, f), (b, 0, f), (c, 1, last)])
      () {
        final width = turn == 0 && word.stretches && opened
            ? wide
            : word.natural * z;
        return (
          middle: Offset(
            start + way * width / 2,
            y + turn * line + (turn == 1 ? (last - f) * 0.5 : 0),
          ),
          width: width,
          size: z,
        );
      }(),
  ];
}

/// Where the sentence [from] goes as it leaves: small, at the [question] of the
/// names.
List<OpeningWord> leavingWords(
  List<OpeningWord> from, {
  required Size size,
  required bool mobile,
  required bool rtl,
  required Rect question,
  required double questionSize,
  required List<WordMeasure> words,
}) {
  final way = rtl ? -1.0 : 1.0;
  if (!mobile) {
    var x = rtl ? question.right : question.left;
    return [
      for (final word in words)
        () {
          final width = word.natural * questionSize;
          final placed = (
            middle: Offset(x + way * width / 2, question.center.dy),
            width: width,
            size: questionSize,
          );
          x += way * (width + _gap * questionSize);
          return placed;
        }(),
    ];
  }
  const shrink = 0.56;
  final middle = from[1].middle.dy;
  final edge = rtl ? size.width - 28 : 28.0;
  return [
    for (final (i, word) in words.indexed)
      () {
        final z = from[i].size * shrink;
        final width = word.natural * z;
        return (
          middle: Offset(
            size.width / 2 + (edge - size.width / 2) * shrink + way * width / 2,
            question.center.dy + 70 + (from[i].middle.dy - middle) * shrink,
          ),
          width: width,
          size: z,
        );
      }(),
  ];
}
