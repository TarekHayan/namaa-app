import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_text.dart';

/// The text sizes of onboarding. They are for its steps only.
abstract final class OnboardingText {
  /// The question of the names: 28/40 on the phone, 44/58 on the computer and
  /// 36/48 in a small window.
  static TextStyle question({required bool mobile, required bool small}) =>
      mobile
      ? _sized(NamaaText.title1, 28, 40)
      : small
      ? _sized(NamaaText.title1, 36, 48)
      : NamaaText.display;

  /// "Nice to meet you": 30/42 on the phone, 44/58 on the computer.
  static TextStyle greeting({required bool mobile}) =>
      mobile ? NamaaText.title1 : NamaaText.display;

  /// The question of the steps that have the small name over them.
  static const TextStyle nextQuestion = NamaaText.title2;

  /// The name of a field, and its message.
  static TextStyle label({required bool mobile}) =>
      mobile ? NamaaText.small : _sized(NamaaText.body, 16, 24);

  /// The words of the main button of the computer.
  static final TextStyle desktopButton = _sized(NamaaText.label, 18, 28);

  static TextStyle _sized(TextStyle style, double size, double line) =>
      style.copyWith(fontSize: size, height: line / size);
}
