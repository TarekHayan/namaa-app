import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:namaa/core/onboarding/logic/onboarding_state.dart';
import 'package:namaa/core/onboarding/stage/onboarding_plan.dart';
import 'package:namaa/core/onboarding/stretch_shape.dart';
import 'package:namaa/core/onboarding/stretch_word.dart';

/// Tells the two controllers where their words go, in the step that shows. The
/// first name is one word that travels through the steps.
class NameWords {
  NameWords(this._words, {required this._changed}) {
    first.addListener(family.poke);
  }

  /// The two words open one after the other.
  static const _opensAfter = [
    Duration(milliseconds: 230),
    Duration(milliseconds: 340),
  ];

  final Map<NameField, StretchController> _words;

  StretchController of(NameField field) => _words[field]!;
  StretchController get first => of(NameField.first);
  StretchController get family => of(NameField.family);

  /// A word has opened: the stage places it again.
  final VoidCallback _changed;
  final List<Timer> _timers = [];
  final List<bool> _open = [false, false];
  bool _began = false;

  /// Where the family name hangs from the first one, as last seen.
  double _familyEdge = 0;
  bool _follows = true;

  bool opened(int word) => _open[word];

  /// Starts the opening of the words, or with [still] has them open.
  void begin({required bool still}) {
    if (still) {
      _open.fillRange(0, 2, true);
    } else if (!_began) {
      for (var i = 0; i < 2; i++) {
        _timers.add(
          Timer(_opensAfter[i], () {
            _open[i] = true;
            _changed();
          }),
        );
      }
    }
    _began = true;
  }

  void dispose() {
    first.removeListener(family.poke);
    for (final timer in _timers) {
      timer.cancel();
    }
  }

  static WordMeasure measure(StretchController word) =>
      (natural: word.shape.natural, stretches: word.shape.stretches);

  /// On the step of the names. With [now], at once.
  void place(OnboardingPlan plan, {required bool now}) {
    _follows = true;
    _fit(first, plan, plan.first, 0, () => plan.first.start, now: now);
    _fit(family, plan, plan.family, 1, () {
      if (plan.mobile) return plan.family.start;
      if (!_follows) return _familyEdge;
      final reach = first.width + first.size * namesGap;
      return _familyEdge = plan.first.start + (plan.rtl ? -reach : reach);
    }, now: now);
    if (!plan.mobile) _keepOnLine(plan.width - plan.side * 2);
  }

  /// On the steps after: the first name is small, and the other one stays.
  void placeSmall(OnboardingPlan plan, {required bool now}) {
    _follows = false;
    final small = plan.smallName(measure(first));
    first.fitInto(
      StretchRoom(
        middle: small.middle,
        width: small.width,
        maxSize: small.size,
        grow: 1,
      ),
      now: now,
    );
  }

  /// At the end: the first name grows to fill the screen.
  void placeGreat(
    ({Offset middle, double width, double size}) room, {
    required bool now,
  }) {
    _follows = false;
    first.fitInto(
      StretchRoom(middle: room.middle, width: room.width, maxSize: room.size),
      now: now,
    );
  }

  void _fit(
    StretchController word,
    OnboardingPlan plan,
    WordPlace place,
    int index,
    double Function() edge, {
    required bool now,
  }) {
    final shape = word.shape;
    var (width: room, start: _, size: most, baseline: baseline) = place;
    var size = fitWord(
      natural: shape.natural,
      stretches: shape.stretches,
      room: room,
      maxSize: most,
    ).size;
    if (!_open[index]) {
      // Closed: as wide as it is written, and smaller when it can only grow.
      size *= shape.stretches ? 1 : 0.8;
      room = shape.natural * size;
      most = size;
    }
    final wide = shape.stretches ? room : shape.natural * size;
    final half = wide / 2;
    final from = switch ((plan.mobile, index)) {
      (false, 1) =>
        plan.first.start +
            (plan.rtl ? -1 : 1) *
                (plan.first.width + plan.first.size * namesGap),
      _ => place.start,
    };
    word.fitInto(
      StretchRoom(
        middle: Offset(
          from + (plan.rtl ? -half : half),
          baseline - size * 0.25,
        ),
        width: room,
        maxSize: most,
        grow: 1,
        anchor: StretchAnchor(
          edge: edge,
          rightward: !plan.rtl,
          baseline: baseline,
        ),
      ),
      now: now,
    );
  }

  /// A new letter takes its room from the stretch at once, so the two words
  /// never touch.
  void _keepOnLine(double line) {
    double over() =>
        first.width + first.size * namesGap + family.width - line - 0.5;
    if (over() <= 0) return;
    if (!first.shape.stretches && !family.shape.stretches) {
      final words = first.width + family.width;
      final share = math.max(0, words - over()) / words;
      first.shrinkTo(first.width * share);
      family.shrinkTo(family.width * share);
      return;
    }
    first.shrinkTo(first.width - over());
    if (over() > 0) family.shrinkTo(family.width - over());
  }
}
