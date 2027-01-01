import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
import 'package:namaa/core/onboarding/logic/onboarding_cubit.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft.dart';
import 'package:namaa/core/onboarding/stage/hidden_text_field.dart';

/// The two fields of the names: what they hold, their focus and their keys.
/// The page owns it and disposes it.
class NameInputs {
  NameInputs(this._cubit, this._context) {
    for (final MapEntry(key: field, value: input) in inputs.entries) {
      input.focus
        ..addListener(() {
          if (!_context.mounted || input.focus.hasFocus) return;
          final name = _cubit.leave(field);
          if (name != input.text.text) input.text.text = name;
        })
        ..onKeyEvent = (_, event) => _key(field, event);
    }
  }

  /// The computer gives the first empty name the focus after this long, when
  /// the page opens and when its step is come back to.
  static const _atStart = Duration(milliseconds: 760);
  static const _backAgain = Duration(milliseconds: 300);

  final OnboardingCubit _cubit;

  /// Of the page.
  final BuildContext _context;
  final Map<NameField, StepInput> inputs = stepInputs(NameField.values);
  Timer? _focusing;

  void dispose() {
    stop();
    disposeInputs(inputs.values);
  }

  /// No focus is given any more.
  void stop() => _focusing?.cancel();

  /// The fields hold what the draft does.
  void mirror(OnboardingDraft draft) {
    for (final MapEntry(key: field, value: input) in inputs.entries) {
      final name = field.of(draft);
      if (input.text.text != name) input.text.text = name;
    }
  }

  void focusSoon({bool back = false}) {
    stop();
    // A phone would open its keyboard over the page.
    if (NamaaDevice.isMobile(_context)) return;
    if (MediaQuery.disableAnimationsOf(_context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _focusEmpty());
    } else {
      _focusing = Timer(back ? _backAgain : _atStart, _focusEmpty);
    }
  }

  void _focusEmpty() {
    final draft = _cubit.state.draft;
    if (!_context.mounted || draft?.step != OnboardingStep.names) return;
    if (inputs.values.any((input) => input.focus.hasFocus)) return;
    final empty = NameField.values.firstWhere(
      (field) => field.of(draft!).isEmpty,
      orElse: () => NameField.family,
    );
    inputs[empty]!.focus.requestFocus();
  }

  void written(NameField field, String raw) {
    final text = _cubit.write(field, raw);
    if (text == raw) return;
    final controller = inputs[field]!.text;
    // A capital letter leaves the word that the keyboard composes as it is.
    final onlyCapital =
        text.length == raw.length &&
        text.characters.skip(1) == raw.characters.skip(1);
    controller.value = onlyCapital
        ? controller.value.copyWith(text: text)
        : TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: text.length),
          );
  }

  KeyEventResult _key(NameField field, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final other = field == NameField.first ? NameField.family : NameField.first;
    if (key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.arrowDown) {
      inputs[other]!.focus.requestFocus();
      return KeyEventResult.handled;
    }
    // While the keyboard composes, Enter is its own.
    if ((key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.numpadEnter) &&
        !inputs[field]!.text.value.composing.isValid) {
      if (event is KeyDownEvent) submitted(field);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void submitted(NameField field) {
    final draft = _cubit.state.draft;
    if (draft == null) return;
    if (field == NameField.first && draft.familyName.isEmpty) {
      inputs[NameField.family]!.focus.requestFocus();
    } else {
      next();
    }
  }

  void next() {
    final missing = _cubit.next();
    final draft = _cubit.state.draft;
    if (draft == null) return;
    mirror(draft);
    if (missing != null) {
      NamaaHaptics.error(_context);
      inputs[missing]!.focus.requestFocus();
    } else {
      stop();
      FocusManager.instance.primaryFocus?.unfocus();
    }
  }
}
