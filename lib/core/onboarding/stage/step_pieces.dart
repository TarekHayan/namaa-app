import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/core/onboarding/logic/onboarding_state.dart';
import 'package:namaa/core/onboarding/stage/onboarding_plan.dart';
import 'package:namaa/core/onboarding/stage/onboarding_type.dart';
import 'package:namaa/core/onboarding/stage/word_marks.dart';
import 'package:namaa/foundation/account/about_user.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

String fieldLabel(NameField field, NamaaStrings strings) => switch (field) {
  NameField.first => strings.onboardingFirstNameLabel,
  NameField.family => strings.onboardingFamilyNameLabel,
};

String genderLabel(Gender gender, NamaaStrings strings) => switch (gender) {
  Gender.male => strings.onboardingGenderMale,
  Gender.female => strings.onboardingGenderFemale,
};

/// What one step puts on the stage, over the whole page. One that is not
/// [shown] fades and takes nothing.
class StepLayer extends StatelessWidget {
  const StepLayer({
    super.key,
    required this.shown,
    required this.child,
    this.fadesIn = false,
  });

  final bool shown;
  final bool fadesIn;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !shown,
    child: ExcludeFocus(
      excluding: !shown,
      child: ExcludeSemantics(
        excluding: !shown,
        child: AnimatedOpacity(
          opacity: shown ? 1 : 0,
          duration: shown && !fadesIn
              ? Duration.zero
              : NamaaMotion.of(context, NamaaMotion.fastExit),
          child: child,
        ),
      ),
    ),
  );
}

/// The arrow to the step before, in a square of [size].
class StepBackButton extends StatelessWidget {
  const StepBackButton({
    super.key,
    required this.size,
    required this.onPressed,
  });

  final double size;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => NamaaIconButton(
    label: MaterialLocalizations.of(context).backButtonTooltip,
    onPressed: onPressed,
    kind: NamaaButtonKind.text,
    // Under it is the name of the person.
    tipBeside: true,
    style: NamaaStyle(height: size, iconSize: NamaaIconSize.md),
    icon: const NamaaIcon(PhosphorIconsLight.caretLeft, directional: true),
  );
}

/// The look of the main button of a step, [height] high.
NamaaStyle stepButtonStyle(OnboardingPlan page, double height) => NamaaStyle(
  height: page.large ? height : (page.mobile ? null : computerButtonHeight),
  corners: page.large
      ? BorderRadius.circular(largeButtonHeight / 2)
      : page.mobile
      ? null
      : BorderRadius.circular(computerButtonHeight / 2),
  text: page.mobile ? null : OnboardingText.desktopButton,
);

/// Puts the main [button] of a step at [at]: across a phone, and on a computer
/// at the end of its row, after the key that does what it does. Each has its
/// own way of coming, [rise].
Widget placeStepButton(
  OnboardingPlan page,
  Rect at, {
  required Widget Function(Widget) rise,
  required Widget button,
}) => page.mobile
    ? Positioned(
        left: at.left,
        width: at.width,
        top: at.top,
        child: rise(button),
      )
    : PositionedDirectional(
        end: page.side,
        top: at.top,
        child: rise(
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: NamaaSpace.s3,
            children: [
              const _EnterHint(key: Key('enter_hint')),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: computerButtonWidth,
                ),
                child: button,
              ),
            ],
          ),
        ),
      );

/// The key that does what the button beside it does.
class _EnterHint extends StatelessWidget {
  const _EnterHint({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: colors.border),
          borderRadius: BorderRadius.circular(NamaaRadius.tip),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          child: Text(
            'Enter',
            textDirection: TextDirection.ltr,
            style: NamaaText.caption.copyWith(color: colors.text2),
          ),
        ),
      ),
    );
  }
}

/// The icon of a message and the room after it.
const double messageIcon = NamaaIconSize.sm, messageIconGap = 6;

/// Something said about what a person wrote, which comes from above and is
/// read out at once.
class StepMessage extends StatelessWidget {
  const StepMessage({
    super.key,
    required this.icon,
    required this.text,
    required this.style,
    required this.color,
  });

  final IconData icon;
  final String text;
  final TextStyle style;

  /// Of the icon and of the words.
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Rise(
      from: -8,
      duration: NamaaMotion.baseEnter,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: messageIconGap,
        children: [
          NamaaIcon(icon, size: messageIcon, color: color),
          Flexible(
            child: Text(text, style: style.copyWith(color: color)),
          ),
        ],
      ),
    ),
  );
}

/// The question of a step after the names, under the small first name. It
/// comes after [delay], again each time [turn] changes.
class NextQuestion extends StatelessWidget {
  const NextQuestion({
    super.key,
    required this.words,
    required this.mobile,
    required this.turn,
    required this.delay,
  });

  final String words;
  final bool mobile;
  final int turn;
  final Duration delay;

  @override
  Widget build(BuildContext context) => Rise(
    turn: turn,
    delay: delay,
    child: Semantics(
      header: true,
      sortKey: const OrdinalSortKey(2),
      child: Text(
        words,
        textAlign: mobile ? TextAlign.center : TextAlign.start,
        style: OnboardingText.nextQuestion.copyWith(
          color: NamaaColors.of(context).text2,
        ),
      ),
    ),
  );
}

/// How high [text] is in [width], at the text size of the user.
double textHeight(
  BuildContext context,
  String text,
  TextStyle style,
  double width,
) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
  )..layout(maxWidth: width);
  final height = painter.height;
  painter.dispose();
  return height;
}
