import 'package:namaa/core/onboarding/logic/name_rule.dart';
import 'package:namaa/foundation/account/about_user.dart';

enum OnboardingStep { names, gender, birthDate }

/// What is being written and is not saved yet.
class OnboardingDraft {
  const OnboardingDraft({
    this.step = OnboardingStep.names,
    this.firstName = '',
    this.familyName = '',
    this.gender,
    this.day = '',
    this.month = '',
    this.year = '',
  });

  final OnboardingStep step;
  final String firstName, familyName;
  final Gender? gender;

  /// The texts that are in the boxes of the birth date.
  final String day, month, year;

  OnboardingDraft copyWith({
    OnboardingStep? step,
    String? firstName,
    String? familyName,
    Gender? gender,
    String? day,
    String? month,
    String? year,
  }) => OnboardingDraft(
    step: step ?? this.step,
    firstName: firstName ?? this.firstName,
    familyName: familyName ?? this.familyName,
    gender: gender ?? this.gender,
    day: day ?? this.day,
    month: month ?? this.month,
    year: year ?? this.year,
  );

  @override
  bool operator ==(Object other) =>
      other is OnboardingDraft &&
      other.step == step &&
      other.firstName == firstName &&
      other.familyName == familyName &&
      other.gender == gender &&
      other.day == day &&
      other.month == month &&
      other.year == year;

  @override
  int get hashCode =>
      Object.hash(step, firstName, familyName, gender, day, month, year);
}

/// The draft to begin with: the [kept] one, or else what the account has
/// [saved], or else for the names what Google calls the person. A kept draft
/// that is still on the names, with none written, takes Google's too.
OnboardingDraft firstDraft({
  OnboardingDraft? kept,
  required AboutUser saved,
  String? googleName,
}) {
  final named = saved.firstName != null || saved.familyName != null;
  final google = splitWholeName(named ? '' : googleName ?? '');
  if (kept != null) {
    final unnamed =
        !named &&
        kept.step == OnboardingStep.names &&
        kept.firstName.isEmpty &&
        kept.familyName.isEmpty;
    return unnamed
        ? kept.copyWith(firstName: google.first, familyName: google.family)
        : kept;
  }
  final date = saved.birthDate;
  return OnboardingDraft(
    firstName: saved.firstName ?? google.first,
    familyName: saved.familyName ?? google.family,
    gender: saved.gender,
    day: date == null ? '' : '${date.day}'.padLeft(2, '0'),
    month: date == null ? '' : '${date.month}'.padLeft(2, '0'),
    year: date == null ? '' : '${date.year}'.padLeft(4, '0'),
  );
}
