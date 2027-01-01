import 'package:material_ui/material_ui.dart';
import 'package:namaa/core/onboarding/gender/gender_words.dart';
import 'package:namaa/core/onboarding/stretch_word.dart';
import 'package:namaa/foundation/account/about_user.dart';

/// The two big words of the choice, over the whole step.
class GenderMarks extends StatelessWidget {
  const GenderMarks({
    super.key,
    required this.words,
    required this.shown,
    required this.chosen,
  });

  final GenderWords words;

  /// The step of the choice is on the screen.
  final bool shown;
  final Gender? chosen;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      child: Stack(
        children: [
          for (final gender in Gender.values)
            Positioned.fill(
              key: ValueKey('word_${gender.name}'),
              child: AnimatedOpacity(
                opacity: shown && words.shows(gender) ? 1 : 0,
                duration: still ? Duration.zero : words.fade(gender),
                child: StretchWord(
                  controller: words.of(gender),
                  ink: chosen == null || chosen == gender
                      ? StretchInk.written
                      : StretchInk.unchosen,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
