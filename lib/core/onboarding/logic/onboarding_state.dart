import 'package:namaa/core/onboarding/logic/birth_date_rule.dart';
import 'package:namaa/core/onboarding/logic/name_rule.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft.dart';

enum NameField {
  first,
  family;

  String of(OnboardingDraft draft) =>
      this == first ? draft.firstName : draft.familyName;

  OnboardingDraft write(OnboardingDraft draft, String name) => this == first
      ? draft.copyWith(firstName: name)
      : draft.copyWith(familyName: name);
}

extension DraftDate on OnboardingDraft {
  DateTexts get date => (day: day, month: month, year: year);

  String textOf(DateBox box) => switch (box) {
    DateBox.day => day,
    DateBox.month => month,
    DateBox.year => year,
  };

  OnboardingDraft withDate(DateTexts texts) =>
      copyWith(day: texts.day, month: texts.month, year: texts.year);
}

/// Why something did not enter a field. [plays] grows with every refusal, so
/// the same one is played again.
typedef NameNotice = ({NameRefusal reason, String refused, int plays});

/// How far the saving of the answers is.
enum SaveState {
  idle,

  /// On its way, and too short to be said.
  saving,

  /// On its way for long enough that the button says so.
  slow,
  failed,
  saved,
}

/// A digit or another sign that did not enter a box of the date. [plays] grows
/// with every refusal.
typedef DateRefusal = ({DateBox box, String refused, int plays});

class OnboardingState {
  const OnboardingState({
    this.draft,
    this.missing = const {},
    this.misses = 0,
    this.notices = const {},
    this.choosing = false,
    this.dateError,
    this.dateShakes = 0,
    this.refusal,
    this.yearNotice = false,
    this.save = SaveState.idle,
    this.leaving = false,
    this.handedOver = false,
  });

  /// Null until it is read.
  final OnboardingDraft? draft;

  /// The names that the button found missing.
  final Set<NameField> missing;

  /// Grows with every press that found one missing.
  final int misses;
  final Map<NameField, NameNotice> notices;

  /// A gender was chosen and its word is on the screen. Nothing else is taken
  /// until the next step comes.
  final bool choosing;

  /// What is wrong with the birth date, as far as it has been said.
  final DateState? dateError;

  /// Grows each time the boxes of the date are to shake.
  final int dateShakes;
  final DateRefusal? refusal;

  /// A year was refused: it is said how one is written.
  final bool yearNotice;
  final SaveState save;

  /// The date and its question are going, after the saving.
  final bool leaving;

  /// What comes after the steps takes over.
  final bool handedOver;

  /// Nothing is taken any more: the answers are on their way or saved.
  bool get locked =>
      save == SaveState.saving ||
      save == SaveState.slow ||
      save == SaveState.saved;

  OnboardingState copyWith({
    OnboardingDraft? draft,
    Set<NameField>? missing,
    int? misses,
    Map<NameField, NameNotice>? notices,
    bool? choosing,
    DateState? Function()? dateError,
    int? dateShakes,
    DateRefusal? refusal,
    bool? yearNotice,
    SaveState? save,
    bool? leaving,
    bool? handedOver,
  }) => OnboardingState(
    draft: draft ?? this.draft,
    missing: missing ?? this.missing,
    misses: misses ?? this.misses,
    notices: notices ?? this.notices,
    choosing: choosing ?? this.choosing,
    dateError: dateError == null ? this.dateError : dateError(),
    dateShakes: dateShakes ?? this.dateShakes,
    refusal: refusal ?? this.refusal,
    yearNotice: yearNotice ?? this.yearNotice,
    save: save ?? this.save,
    leaving: leaving ?? this.leaving,
    handedOver: handedOver ?? this.handedOver,
  );
}
