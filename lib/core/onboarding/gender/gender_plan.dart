import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:namaa/core/onboarding/stage/onboarding_plan.dart';
import 'package:namaa/foundation/account/about_user.dart';

/// Where one of the two words goes: the middle of it, the room it has, its
/// biggest size there, and how much it grows when it cannot stretch.
typedef GenderPlace = ({Offset middle, double room, double size, double grow});

/// The places of the step of the choice, as approved in the design. Numbers
/// only, in the coordinates of the page.
@immutable
class GenderPlan {
  GenderPlan(this.page, {required this.words, double questionHeight = 34})
    : _top = math.max(
        page.namePlace.top +
            (page.mobile
                ? 88
                : page.small
                ? 100
                : 124),
        page.nextQuestion + questionHeight + 4,
      );

  /// A stretched word is this much wider than it is written.
  static const double _stretched = 1.55;

  final OnboardingPlan page;

  /// Of the words of a man and of a woman.
  final (WordMeasure, WordMeasure) words;
  final double _top;

  /// All the screen under the question.
  Rect get all => Rect.fromLTRB(0, _top, page.width, page.visible);

  /// The half of a word, which is all of it to press: one over the other on a
  /// phone, side by side on a computer.
  Rect area(Gender gender) {
    final all = this.all;
    final first = gender == Gender.male;
    if (page.mobile) {
      final half = all.height / 2;
      return Rect.fromLTWH(0, all.top + (first ? 0 : half), all.width, half);
    }
    final half = all.width / 2;
    return Rect.fromLTWH(
      first == page.rtl ? half : 0,
      all.top,
      half,
      all.height,
    );
  }

  /// The line between the halves of a computer.
  Rect get line => Rect.fromLTWH(
    page.width / 2 - (page.rtl ? 1 : 0),
    all.top + all.height * 0.12,
    1,
    all.height * 0.72,
  );

  WordMeasure _word(Gender gender) =>
      gender == Gender.male ? words.$1 : words.$2;

  /// In its half. A [hot] word is stretched, or a little bigger.
  GenderPlace rest(Gender gender, {bool hot = false}) {
    final half = area(gender);
    final word = _word(gender);
    final widest = math.max(words.$1.natural, words.$2.natural);
    var size = math.min<double>(page.mobile ? 104 : 150, half.height * 0.5);
    if (!word.stretches && widest > 0) {
      size = math.min(size, half.width * 0.56 / widest);
    }
    final room = half.width - 72;
    return (
      middle: half.center - Offset(0, page.mobile ? 0 : 16),
      room: word.stretches
          ? math.min(room, word.natural * size * (hot ? _stretched : 1))
          : room,
      size: size,
      grow: hot && !word.stretches ? 1.08 : 1,
    );
  }

  /// The chosen word across the screen.
  GenderPlace flood(Gender gender) {
    final all = this.all;
    return (
      middle: all.center - Offset(0, page.mobile ? 20 : 16),
      room: all.width - (page.mobile ? 56 : 112),
      size: page.mobile
          ? math.min(140, all.height * 0.24)
          : math.min(210, all.height * 0.42),
      grow: page.rtl ? 1 : 1.12,
    );
  }
}
