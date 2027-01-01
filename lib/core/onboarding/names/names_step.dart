import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/core/onboarding/logic/onboarding_state.dart';
import 'package:namaa/core/onboarding/names/name_inputs.dart';
import 'package:namaa/core/onboarding/names/name_parts.dart';
import 'package:namaa/core/onboarding/stage/hidden_text_field.dart';
import 'package:namaa/core/onboarding/stage/onboarding_plan.dart';
import 'package:namaa/core/onboarding/stage/onboarding_type.dart';
import 'package:namaa/core/onboarding/stage/step_pieces.dart';
import 'package:namaa/core/onboarding/stage/word_marks.dart';
import 'package:namaa/core/sign_in/pieces/form_parts.dart';
import 'package:namaa/l10n/namaa_strings.dart';

/// The step of the names: the question, the two lines, and the ways on and
/// out. The words on the lines are drawn by the stage.
class NamesStep extends StatelessWidget {
  const NamesStep({
    super.key,
    required this.plan,
    required this.state,
    required this.shown,
    required this.turn,
    required this.names,
    required this.onSignOut,
  });

  final OnboardingPlan plan;
  final OnboardingState state;
  final bool shown;

  /// Grows each time the step is come into.
  final int turn;
  final NameInputs names;
  final VoidCallback onSignOut;

  /// Between the first thing of the step that rises and each one after it, and
  /// the wait when the page opens.
  static const _step = Duration(milliseconds: 50);
  static const _opening = Duration(milliseconds: 240);

  /// The heights of the small words of [first], the plan at the text size of
  /// the design, as large text makes them.
  static StepHeights heights(
    BuildContext context,
    OnboardingPlan first,
    OnboardingState state,
  ) {
    final strings = NamaaStrings.of(context);
    final mobile = first.mobile;
    double label(NameField field, double width) => NameLabel.heightOf(
      context,
      label: fieldLabel(field, strings),
      message: NameMessage.of(strings, state, field),
      mobile: mobile,
      large: true,
      width: width,
    );
    final wide = first.width - first.side * 2;
    final one = label(NameField.first, first.firstLine.width);
    final two = label(NameField.family, first.familyLine.width);
    final footWords = TextPainter(
      text: TextSpan(
        text:
            '${strings.onboardingNotYourAccount} '
            '${strings.onboardingSignOutLink}',
        style: NamaaText.label,
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final rows = (footWords.width / (wide - NamaaSpace.s2)).ceil();
    final foot = math.max(48.0, footWords.height * rows + NamaaSpace.s2);
    footWords.dispose();
    return (
      question: textHeight(
        context,
        strings.onboardingNameTitle,
        OnboardingText.question(mobile: mobile, small: first.small),
        wide,
      ),
      // The names of the computer stay on one line, under the higher label.
      firstLabel: mobile ? one : math.max(one, two),
      familyLabel: mobile ? two : math.max(one, two),
      button: math.max(largeButtonHeight, first.button.height),
      foot: foot,
    );
  }

  Widget _rise(int order, Widget child) => Rise(
    turn: turn,
    delay: (turn == 0 ? _opening : Duration.zero) + _step * order,
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final strings = NamaaStrings.of(context);
    final mobile = plan.mobile;
    final button = plan.button;
    Widget label(NameField field, Rect at) {
      final child = _rise(
        1 + field.index,
        NameLabel(
          label: fieldLabel(field, strings),
          message: NameMessage.of(strings, state, field),
          mobile: mobile,
          large: plan.large,
        ),
      );
      final rtl = plan.rtl;
      // A message of the computer may be longer than its word.
      return !mobile && !plan.large
          ? Positioned(
              top: at.top,
              left: rtl ? null : at.left,
              right: rtl ? plan.width - at.right : null,
              child: child,
            )
          : Positioned(
              left: at.left,
              width: at.width,
              top: at.top,
              child: child,
            );
    }

    Widget line(NameField field, Rect at) {
      final input = names.inputs[field]!;
      return Positioned.fromRect(
        rect: at,
        child: FocusTraversalOrder(
          order: NumericFocusOrder(1.0 + field.index),
          child: Semantics(
            sortKey: OrdinalSortKey(2.0 + field.index),
            child: HiddenTextField(
              key: Key('field_${field.name}'),
              controller: input.text,
              focusNode: input.focus,
              label: fieldLabel(field, strings),
              hint: NameMessage.of(strings, state, field)?.text,
              isRequired: true,
              keyboardType: TextInputType.name,
              textCapitalization: TextCapitalization.words,
              autofillHint: field == NameField.first
                  ? AutofillHints.givenName
                  : AutofillHints.familyName,
              action: field == NameField.first
                  ? TextInputAction.next
                  : TextInputAction.done,
              onChanged: (raw) => names.written(field, raw),
              onSubmitted: () => names.submitted(field),
            ),
          ),
        ),
      );
    }

    final mainButton = Semantics(
      sortKey: const OrdinalSortKey(4),
      child: FocusTraversalOrder(
        order: const NumericFocusOrder(3),
        child: NamaaButton(
          key: const Key('main_button'),
          label: strings.onboardingMainButton,
          onPressed: names.next,
          expand: mobile,
          style: stepButtonStyle(plan, button.height),
        ),
      ),
    );
    return StepLayer(
      shown: shown,
      child: FocusTraversalGroup(
        policy: OrderedTraversalPolicy(),
        child: AutofillGroup(
          child: Stack(
            children: [
              line(NameField.first, plan.firstLine),
              line(NameField.family, plan.familyLine),
              label(NameField.first, plan.firstLabel),
              label(NameField.family, plan.familyLabel),
              placeStepButton(
                plan,
                button,
                rise: (child) => _rise(3, child),
                button: mainButton,
              ),
              // Last: these leave while the keyboard is up, and a field that
              // changes its place here is made anew and loses the keyboard.
              if (!plan.keyboard)
                Positioned(
                  left: plan.question.left,
                  width: plan.question.width,
                  top: plan.question.top,
                  child: _rise(
                    0,
                    Semantics(
                      header: true,
                      sortKey: const OrdinalSortKey(1),
                      child: Text(
                        strings.onboardingNameTitle,
                        key: const Key('question'),
                        textAlign: mobile ? TextAlign.center : TextAlign.start,
                        style: OnboardingText.question(
                          mobile: mobile,
                          small: plan.small,
                        ).copyWith(color: NamaaColors.of(context).text2),
                      ),
                    ),
                  ),
                ),
              if (!plan.keyboard) _foot(context, plan, strings),
            ],
          ),
        ),
      ),
    );
  }

  /// The account screens keep this line at its start on the computer; with
  /// large text the design has it in the middle.
  Widget _footPlace(OnboardingPlan plan, Widget line) =>
      !plan.mobile && plan.large
      // With no width to fill, the line is only as wide as its words.
      ? UnconstrainedBox(constrainedAxis: Axis.vertical, child: line)
      : line;

  /// "Not your account?" with the way out.
  Widget _foot(
    BuildContext context,
    OnboardingPlan plan,
    NamaaStrings strings,
  ) {
    final line = _rise(
      4,
      Semantics(
        sortKey: const OrdinalSortKey(5),
        child: FocusTraversalOrder(
          order: const NumericFocusOrder(4),
          child: _footPlace(
            plan,
            otherScreen(
              context,
              words: strings.onboardingNotYourAccount,
              link: strings.onboardingSignOutLink,
              onPressed: onSignOut,
            ),
          ),
        ),
      ),
    );
    return plan.mobile
        ? Positioned(
            left: plan.foot.left,
            width: plan.foot.width,
            top: plan.foot.top,
            child: line,
          )
        : PositionedDirectional(
            start: plan.side,
            end: plan.large ? plan.side : null,
            top: plan.foot.top,
            height: plan.foot.height,
            child: line,
          );
  }
}
