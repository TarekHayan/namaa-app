import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
import 'package:namaa/core/onboarding/logic/name_rule.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft.dart';
import 'package:namaa/core/onboarding/logic/onboarding_state.dart';
import 'package:namaa/core/onboarding/stage/hidden_text_field.dart';
import 'package:namaa/core/onboarding/stage/name_words.dart';
import 'package:namaa/core/onboarding/stage/word_marks.dart';
import 'package:namaa/core/onboarding/stretch_word.dart';

/// A refused letter in the air.
typedef _Flight = ({
  Key key,
  String letter,
  Offset at,
  double side,
  double size,
});

/// The two big names over the whole step, with what moves around them: the
/// shake, the refused letter and the cursor.
class NameMarks extends StatefulWidget {
  const NameMarks({
    super.key,
    required this.state,
    required this.words,
    required this.inputs,
    required this.mobile,
    this.away = false,
  });

  final OnboardingState state;
  final NameWords words;
  final Map<NameField, StepInput> inputs;
  final bool mobile;

  /// The small name has no room.
  final bool away;

  @override
  State<NameMarks> createState() => _NameMarksState();
}

class _NameMarksState extends State<NameMarks> {
  /// Grows each time a word is to shake.
  final Map<NameField, int> _shakes = {
    for (final field in NameField.values) field: 0,
  };
  final List<_Flight> _flights = [];

  OnboardingDraft get _draft => widget.state.draft!;
  bool get _onNames => _draft.step == OnboardingStep.names;

  @override
  void initState() {
    super.initState();
    for (final input in widget.inputs.values) {
      input.focus.addListener(_redraw);
    }
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(NameMarks old) {
    super.didUpdateWidget(old);
    final before = old.state, now = widget.state;
    for (final field in NameField.values) {
      final notice = now.notices[field];
      final refused = notice != null && notice != before.notices[field];
      final missed = now.misses > before.misses && now.missing.contains(field);
      if (!refused && !missed) continue;
      _shakes[field] = _shakes[field]! + 1;
      if (refused) {
        NamaaHaptics.tick(context);
        if (notice.reason == NameRefusal.notALetter) _fly(field, notice);
      }
    }
  }

  /// Whether the word of [field] is read to the right from its start.
  bool _rightward(String text) {
    if (text.isEmpty) return Directionality.of(context) == TextDirection.rtl;
    return !RegExp(r'[\u0590-\u08ff]').hasMatch(text);
  }

  void _fly(NameField field, NameNotice notice) {
    if (MediaQuery.disableAnimationsOf(context)) return;
    // After the word has its new shape.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final word = widget.words.of(field);
      final side = _rightward(field.of(_draft)) ? 1.0 : -1.0;
      setState(
        () => _flights.add((
          key: UniqueKey(),
          letter: notice.refused.characters.take(3).toString(),
          at: word.middle + Offset(side * (word.width / 2 + 10), 0),
          side: side,
          size: word.size * 0.6,
        )),
      );
    });
  }

  @override
  void dispose() {
    for (final input in widget.inputs.values) {
      input.focus.removeListener(_redraw);
    }
    super.dispose();
  }

  StretchInk _ink(NameField field) {
    if (!_onNames) return StretchInk.written;
    if (widget.state.missing.contains(field)) return StretchInk.missing;
    return field.of(_draft).isEmpty ? StretchInk.faint : StretchInk.written;
  }

  Iterable<Widget> _bigWords(BuildContext context) sync* {
    final still = MediaQuery.disableAnimationsOf(context);
    for (final field in NameField.values) {
      yield Positioned.fill(
        key: ValueKey('word_${field.name}'),
        child: IgnorePointer(
          child: AnimatedOpacity(
            opacity:
                widget.words.opened(field.index) &&
                    (_onNames || (field == NameField.first && !widget.away))
                ? 1
                : 0,
            duration: still ? Duration.zero : NamaaMotion.fastEnter,
            child: Shake(
              plays: _shakes[field]!,
              child: StretchWord(
                controller: widget.words.of(field),
                ink: _ink(field),
              ),
            ),
          ),
        ),
      );
    }
    for (final field in NameField.values) {
      if (!_onNames || !widget.inputs[field]!.focus.hasFocus) continue;
      final rightward = _rightward(field.of(_draft));
      yield Positioned.fill(
        key: ValueKey('cursor_${field.name}'),
        child: WordCursor(
          controller: widget.words.of(field),
          rightward: rightward,
          gap: widget.mobile ? 7 : 14,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      ..._bigWords(context),
      for (final flight in _flights)
        FlyingLetter(
          key: flight.key,
          letter: flight.letter,
          at: flight.at,
          direction: flight.side,
          size: flight.size,
          onDone: () {
            if (mounted) setState(() => _flights.remove(flight));
          },
        ),
    ],
  );
}
