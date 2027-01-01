import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/core/onboarding/logic/name_rule.dart';
import 'package:namaa/core/onboarding/logic/onboarding_state.dart';
import 'package:namaa/core/onboarding/stage/onboarding_type.dart';
import 'package:namaa/core/onboarding/stage/step_pieces.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// What is said about one name: that it is missing, or why something did not
/// enter it.
@immutable
class NameMessage {
  const NameMessage(this.text, {required this.missing});

  /// A refusal is told over a missing name.
  static NameMessage? of(
    NamaaStrings strings,
    OnboardingState state,
    NameField field,
  ) {
    final notice = state.notices[field];
    if (notice != null) {
      return NameMessage(switch (notice.reason) {
        NameRefusal.notALetter => strings.onboardingNameLettersOnly,
        NameRefusal.tooLong => strings.onboardingNameTooLong,
      }, missing: false);
    }
    if (!state.missing.contains(field)) return null;
    return NameMessage(
      field == NameField.first
          ? strings.onboardingFirstNameMissing
          : strings.onboardingFamilyNameMissing,
      missing: true,
    );
  }

  final String text;
  final bool missing;

  @override
  bool operator ==(Object other) =>
      other is NameMessage && other.text == text && other.missing == missing;

  @override
  int get hashCode => Object.hash(text, missing);
}

/// The name of a field with its message, over or under its line.
class NameLabel extends StatelessWidget {
  const NameLabel({
    super.key,
    required this.label,
    required this.message,
    required this.mobile,
    required this.large,
  });

  final String label;
  final NameMessage? message;
  final bool mobile, large;

  static double _gap(bool mobile) => mobile ? 12 : 20;

  /// Its height in a field [width] wide, with the text size of the user.
  static double heightOf(
    BuildContext context, {
    required String label,
    required NameMessage? message,
    required bool mobile,
    required bool large,
    required double width,
  }) {
    final style = OnboardingText.label(mobile: mobile);
    Size measure(String text, double room) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: room);
      final size = painter.size;
      painter.dispose();
      return size;
    }

    final least = mobile ? 22.0 : 24.0;
    if (!large) return least;
    final name = measure(label, width);
    if (message == null) return math.max(least, name.height);
    final said = measure(
      message.text,
      math.max(0, width - messageIcon - messageIconGap),
    );
    final beside =
        name.width + _gap(mobile) + messageIcon + messageIconGap + said.width;
    return beside <= width
        ? math.max(name.height, said.height)
        : name.height + math.max(said.height, messageIcon);
  }

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    final style = OnboardingText.label(mobile: mobile);
    // The field says its name by itself.
    final name = ExcludeSemantics(
      child: Text(label, style: style.copyWith(color: colors.text2)),
    );
    final message = this.message;
    final said = message == null
        ? null
        : StepMessage(
            key: ValueKey(message.text),
            icon: message.missing
                ? PhosphorIconsLight.warningCircle
                : PhosphorIconsLight.info,
            text: message.text,
            style: style,
            color: message.missing ? colors.danger : colors.text,
          );
    if (large) {
      return Wrap(
        alignment: mobile ? WrapAlignment.spaceBetween : WrapAlignment.start,
        spacing: _gap(mobile),
        children: [name, ?said],
      );
    }
    return Row(
      mainAxisSize: mobile ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: mobile
          ? MainAxisAlignment.spaceBetween
          : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: _gap(mobile),
      children: [name, ?said],
    );
  }
}
