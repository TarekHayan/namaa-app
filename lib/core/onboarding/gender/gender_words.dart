import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/core/onboarding/gender/gender_plan.dart';
import 'package:namaa/core/onboarding/stretch_word.dart';
import 'package:namaa/foundation/account/about_user.dart';

/// Tells the controllers of the two words of the choice where they go, and
/// which of them shows.
class GenderWords {
  GenderWords(this._words, {required this._changed});

  /// The words come one after the other into a step that is new, and together
  /// into one that is come back to, once the first name has gone by.
  static const _opensAfter = [
    Duration(milliseconds: 300),
    Duration(milliseconds: 380),
  ];
  static const _opensAgainAfter = Duration(milliseconds: 60);

  /// The chosen word leaves after this long, and the other one at once, in
  /// this long.
  static const _chosenLeaves = Duration(milliseconds: 720);
  static const _otherFades = Duration(milliseconds: 80);

  /// What a word that has not opened yet is of its size.
  static const double _closed = 0.8;

  final Map<Gender, StretchController> _words;

  /// Something shows or leaves: the stage builds again.
  final VoidCallback _changed;
  final List<Timer> _timers = [];
  final Set<Gender> _open = {};
  Gender? _flooded;
  bool _gone = false;

  StretchController of(Gender gender) => _words[gender]!;

  /// The step is come into: both words open again, or with [still] are open.
  void enter({required bool back, required bool still}) {
    _cancel();
    _open.clear();
    _flooded = null;
    _gone = false;
    if (still) {
      _open.addAll(Gender.values);
      return;
    }
    for (final gender in Gender.values) {
      _after(
        back ? _opensAgainAfter : _opensAfter[gender.index],
        () => _open.add(gender),
      );
    }
  }

  /// [gender] takes the screen, and then leaves it.
  void flood(Gender gender) {
    if (_flooded == gender) return;
    _flooded = gender;
    _after(_chosenLeaves, () => _gone = true);
  }

  void _after(Duration delay, VoidCallback change) => _timers.add(
    Timer(delay, () {
      change();
      _changed();
    }),
  );

  bool shows(Gender gender) =>
      _flooded == null ? _open.contains(gender) : gender == _flooded && !_gone;

  Duration fade(Gender gender) {
    final other = _flooded != null && gender != _flooded;
    return other ? _otherFades : NamaaMotion.fastEnter;
  }

  /// Puts the words where [plan] has them. The [hot] one, under the pointer or
  /// the keyboard, and the [chosen] one are stretched. With [now], at once.
  void place(
    GenderPlan plan, {
    required Gender? hot,
    required Gender? chosen,
    required bool now,
  }) {
    for (final gender in Gender.values) {
      final flooded = _flooded;
      // The other one leaves from where it is.
      if (flooded != null && flooded != gender) continue;
      final closed = !_open.contains(gender);
      final to = flooded != null
          ? plan.flood(gender)
          : plan.rest(gender, hot: hot == gender || chosen == gender);
      final share = closed ? _closed : 1.0;
      of(gender).fitInto(
        StretchRoom(
          middle: to.middle,
          width: to.room * share,
          maxSize: to.size * share,
          grow: to.grow,
        ),
        now: now || closed,
      );
    }
  }

  void _cancel() {
    for (final timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
  }

  void dispose() => _cancel();
}
