import 'package:material_ui/material_ui.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/core/onboarding/stage/onboarding_type.dart';
import 'package:namaa/core/onboarding/stage/word_marks.dart';

/// "Nice to meet you", over the name, which is drawn: the two are read as one.
class Greeting extends StatelessWidget {
  const Greeting({super.key, required this.name, required this.mobile});

  final String name;
  final bool mobile;

  /// After the name has set off.
  static const comes = Duration(milliseconds: 460);

  @override
  Widget build(BuildContext context) {
    final words = NamaaStrings.of(context).onboardingGreeting;
    return Semantics(
      container: true,
      liveRegion: true,
      label: '$words $name',
      child: ExcludeSemantics(
        child: Rise(
          delay: comes,
          child: Text(
            words,
            key: const Key('greeting'),
            textAlign: mobile ? TextAlign.center : TextAlign.start,
            style: OnboardingText.greeting(mobile: mobile)
                .copyWith(color: NamaaColors.of(context).text2),
          ),
        ),
      ),
    );
  }
}
