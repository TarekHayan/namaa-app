import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namaa/core/onboarding/logic/birth_date_rule.dart';
import 'package:namaa/core/onboarding/logic/name_rule.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft.dart';
import 'package:namaa/core/onboarding/logic/onboarding_state.dart';
import 'package:namaa/foundation/account/about_user.dart';

export 'package:namaa/core/onboarding/logic/onboarding_state.dart';

/// Holds what is being written and drives the steps. Every change is written
/// down, one after the other.
class OnboardingCubit extends Cubit<OnboardingState> {
  OnboardingCubit({
    required Future<OnboardingDraft> Function() load,
    required this._keep,
    required this._finish,
    required this._clock,
    required this._report,
  }) : super(const OnboardingState()) {
    unawaited(_load(load));
  }

  /// A notice goes by itself after this long.
  static const noticeStays = Duration(milliseconds: 4200);

  /// The chosen word stays this long before the next step.
  static const chosenStays = Duration(milliseconds: 880);

  /// A saving that takes longer than this is said on the button.
  static const slowAfter = Duration(milliseconds: 600);

  /// After a saving: how long the button says it, and when the next part takes
  /// over.
  static const savedStays = Duration(milliseconds: 340);
  static const handsOverAfter = Duration(milliseconds: 540);

  final Future<void> Function(OnboardingDraft draft) _keep;
  final Future<void> Function(AboutUser about) _finish;

  /// What day it is today.
  final DateTime Function() _clock;

  /// Where what nobody expected is told.
  final void Function(Object error, StackTrace stack) _report;
  Timer? _choosing, _yearSaid, _slow, _leaving, _handing;
  Future<void> _writing = Future.value();
  bool _dropped = false;
  final Map<NameField, Timer> _timers = {};

  Future<void> _load(Future<OnboardingDraft> Function() load) async {
    var draft = const OnboardingDraft();
    try {
      draft = await load();
    } catch (error, stack) {
      addError(error, stack);
    }
    if (isClosed) return;
    // A day that the month does not have is said as soon as it is there.
    final check = checkBirthDate(draft.date, _clock());
    emit(
      state.copyWith(
        draft: draft,
        dateError: () =>
            check.state == DateState.noSuchDay ? check.state : null,
      ),
    );
  }

  @override
  void onError(Object error, StackTrace stackTrace) {
    _report(error, stackTrace);
    super.onError(error, stackTrace);
  }

  /// Takes what the field of [field] now holds, and gives what it may hold.
  String write(NameField field, String raw) {
    final draft = state.draft;
    if (draft == null) return raw;
    final before = field.of(draft);
    final clean = cleanName(raw, before: before);
    final reason = clean.reason;
    // Nothing new, as when the keyboard sends the same word again.
    if (reason == null && raw == before) return before;
    final old = state.notices[field];
    final notices = {...state.notices}..remove(field);
    _timers.remove(field)?.cancel();
    if (reason != null) {
      notices[field] = (
        reason: reason,
        refused: clean.refused,
        plays: (old?.plays ?? 0) + 1,
      );
      _timers[field] = Timer(noticeStays, () => _quiet(field));
    }
    _set(
      state.copyWith(
        draft: field.write(draft, clean.text),
        notices: notices,
        missing: clean.text.isEmpty
            ? null
            : ({...state.missing}..remove(field)),
      ),
    );
    return clean.text;
  }

  /// The field was left: no separator stays at its end, and no notice.
  String leave(NameField field) {
    final draft = state.draft;
    if (draft == null) return '';
    _quiet(field);
    final name = endName(field.of(draft));
    if (name != field.of(draft)) {
      _set(state.copyWith(draft: field.write(state.draft!, name)));
    }
    return name;
  }

  void _quiet(NameField field) {
    _timers.remove(field)?.cancel();
    if (isClosed || !state.notices.containsKey(field)) return;
    emit(state.copyWith(notices: {...state.notices}..remove(field)));
  }

  /// The button. Gives the first field that is missing, or goes on.
  NameField? next() {
    var draft = state.draft;
    if (draft == null || draft.step != OnboardingStep.names) return null;
    leave(NameField.first);
    leave(NameField.family);
    draft = state.draft!;
    final missing = {
      for (final field in NameField.values)
        if (field.of(draft).isEmpty) field,
    };
    if (missing.isNotEmpty) {
      emit(state.copyWith(missing: missing, misses: state.misses + 1));
      return missing.first;
    }
    _set(
      state.copyWith(
        draft: draft.copyWith(step: OnboardingStep.gender),
        missing: const {},
      ),
    );
    return null;
  }

  /// The choice goes on by itself, once its word has been seen. With [still]
  /// at once.
  void choose(Gender gender, {bool still = false}) {
    final draft = state.draft;
    if (draft == null ||
        draft.step != OnboardingStep.gender ||
        state.choosing) {
      return;
    }
    if (still) {
      _set(
        state.copyWith(
          draft: draft.copyWith(gender: gender, step: OnboardingStep.birthDate),
        ),
      );
      return;
    }
    _set(state.copyWith(draft: draft.copyWith(gender: gender), choosing: true));
    _choosing = Timer(chosenStays, () {
      if (isClosed) return;
      _set(
        state.copyWith(
          draft: state.draft!.copyWith(step: OnboardingStep.birthDate),
          choosing: false,
        ),
      );
    });
  }

  bool get _onDate =>
      state.draft?.step == OnboardingStep.birthDate &&
      !state.locked &&
      !_dropped;

  /// Takes what the field of [box] now holds. Gives the box that gets the focus
  /// now, if another one does.
  DateBox? writeDate(DateBox box, String raw) {
    if (!_onDate) return null;
    final draft = state.draft!;
    final today = _clock();
    final text = westernDigits(raw);
    final old = draft.textOf(box);
    // The caret is at the end, so a paste into a box that holds something
    // comes after what it held. What was pasted is read alone first.
    final added = old.isNotEmpty && text.startsWith(old)
        ? readWholeDate(text.substring(old.length), today)
        : null;
    final whole = added ?? readWholeDate(text, today);
    if (whole != null) {
      _writeDate(whole);
      return DateBox.year;
    }
    final separated = RegExp(r'[\s/.\-]$').hasMatch(text);
    final most = box == DateBox.year ? 4 : 2;
    final digits = text.replaceAll(RegExp(r'\D'), '');
    final kept = digits.length > most ? digits.substring(0, most) : digits;
    String refused() {
      final left = text.replaceFirst(old, '');
      return left.isEmpty ? text : left;
    }

    if (kept.isNotEmpty && !canStand(box, kept, today)) {
      _refuse(box, refused());
      return null;
    }
    // A letter or a sign that is not a separator.
    if (!separated && kept == old && RegExp(r'\D').hasMatch(text)) {
      _refuse(box, refused());
    } else {
      _quietYear();
    }
    _writeDate((
      day: box == DateBox.day ? kept : draft.day,
      month: box == DateBox.month ? kept : draft.month,
      year: box == DateBox.year ? kept : draft.year,
    ));
    final filled = kept.length > old.length && (isFull(box, kept) || separated);
    final moves = filled || (separated && kept.isNotEmpty);
    return moves && box != DateBox.year ? DateBox.values[box.index + 1] : null;
  }

  /// Any change takes the message away, unless the day is still not there.
  void _writeDate(DateTexts texts) {
    final draft = state.draft!;
    if (texts == draft.date) return;
    final missing =
        checkBirthDate(texts, _clock()).state == DateState.noSuchDay;
    final appears = missing && state.dateError != DateState.noSuchDay;
    _set(
      state.copyWith(
        draft: draft.withDate(texts),
        dateError: () => missing ? DateState.noSuchDay : null,
        dateShakes: appears ? state.dateShakes + 1 : null,
        save: SaveState.idle,
      ),
    );
  }

  void _refuse(DateBox box, String refused) {
    final year = box == DateBox.year;
    _yearSaid?.cancel();
    if (year) _yearSaid = Timer(noticeStays, _quietYear);
    emit(
      state.copyWith(
        refusal: (
          box: box,
          refused: refused,
          plays: (state.refusal?.plays ?? 0) + 1,
        ),
        yearNotice: year,
      ),
    );
  }

  void _quietYear() {
    _yearSaid?.cancel();
    if (!isClosed && state.yearNotice) {
      emit(state.copyWith(yearNotice: false));
    }
  }

  /// The field of [box] was left: a lone 0 is not a day or a month.
  void leaveBox(DateBox box) {
    if (!_onDate) return;
    _quietYear();
    final draft = state.draft!;
    if (box == DateBox.year || draft.textOf(box) != '0') return;
    _writeDate((
      day: box == DateBox.day ? '' : draft.day,
      month: box == DateBox.month ? '' : draft.month,
      year: draft.year,
    ));
  }

  /// The whole date was left: what is wrong with it is said.
  void leaveDate() {
    if (!_onDate) return;
    final found = checkBirthDate(state.draft!.date, _clock()).state;
    if (found == DateState.fine || found == DateState.empty) return;
    emit(state.copyWith(dateError: () => found));
  }

  void clearDate() {
    if (!_onDate) return;
    _quietYear();
    _writeDate((day: '', month: '', year: ''));
  }

  /// The button of the last step. With a date that is wrong, gives the box that
  /// gets the focus. Otherwise saves the answers.
  DateBox? submit() {
    if (!_onDate) return null;
    final draft = state.draft!;
    final check = checkBirthDate(draft.date, _clock());
    if (check.state != DateState.fine && check.state != DateState.empty) {
      emit(
        state.copyWith(
          dateError: () => check.state,
          dateShakes: state.dateShakes + 1,
          save: SaveState.idle,
        ),
      );
      return switch (check.state) {
        DateState.noYear => DateBox.year,
        DateState.incomplete => DateBox.values.firstWhere(
          // A lone 0 is no day and no month. It comes first: leaving its box
          // would empty it, and take the message away.
          (box) => draft.textOf(box) == '0',
          orElse: () => DateBox.values.firstWhere(
            (box) => draft.textOf(box).isEmpty,
            orElse: () => DateBox.year,
          ),
        ),
        _ => DateBox.day,
      };
    }
    unawaited(
      _save(
        AboutUser(
          firstName: draft.firstName,
          familyName: draft.familyName,
          gender: draft.gender,
          birthDate: check.date,
        ),
      ),
    );
    return null;
  }

  /// After the last change of the draft is written, so that a late one cannot
  /// bring the draft back.
  Future<void> _save(AboutUser about) async {
    _quietYear();
    emit(state.copyWith(save: SaveState.saving, dateError: () => null));
    _slow = Timer(slowAfter, () => emit(state.copyWith(save: SaveState.slow)));
    final saving = _writing.then((_) => _finish(about));
    // [close] waits for it too.
    _writing = saving.catchError((Object _) {});
    try {
      await saving;
    } catch (error, stack) {
      _slow?.cancel();
      addError(error, stack);
      if (isClosed) return;
      emit(state.copyWith(save: SaveState.failed));
      return;
    }
    _slow?.cancel();
    if (isClosed) return;
    emit(state.copyWith(save: SaveState.saved));
    _leaving = Timer(savedStays, () => emit(state.copyWith(leaving: true)));
    _handing = Timer(
      handsOverAfter,
      () => emit(state.copyWith(handedOver: true)),
    );
  }

  /// The step before. A choice that is on its way is not taken back.
  void back() {
    final draft = state.draft;
    if (draft == null || state.choosing || state.locked) return;
    final before = switch (draft.step) {
      OnboardingStep.names => null,
      OnboardingStep.gender => OnboardingStep.names,
      OnboardingStep.birthDate => OnboardingStep.gender,
    };
    if (before == null) return;
    _quietYear();
    _set(
      state.copyWith(
        draft: draft.copyWith(step: before),
        save: SaveState.idle,
      ),
    );
  }

  /// Keeps the draft as it is, though nothing was written.
  void keep() {
    final draft = state.draft;
    if (draft != null && !_dropped) _write(() => _keep(draft));
  }

  void _set(OnboardingState next) {
    final changed = next.draft != state.draft;
    emit(next);
    if (!changed || _dropped) return;
    final draft = next.draft!;
    _write(() => _keep(draft));
  }

  void _write(Future<void> Function() work) {
    _writing = _writing.then((_) => work()).catchError((
      Object error,
      StackTrace stack,
    ) {
      addError(error, stack);
    });
  }

  /// The answers came from elsewhere: [drop] forgets what was written here,
  /// after what is still being written, and nothing is written from now on.
  void forget(Future<void> Function() drop) {
    _dropped = true;
    _write(drop);
  }

  /// Ends once the last change is written.
  @override
  Future<void> close() async {
    for (final timer in _timers.values) {
      timer.cancel();
    }
    for (final timer in [_choosing, _yearSaid, _slow, _leaving, _handing]) {
      timer?.cancel();
    }
    final closing = super.close();
    await _writing;
    await closing;
  }
}
