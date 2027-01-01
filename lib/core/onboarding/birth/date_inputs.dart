import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/core/onboarding/logic/birth_date_rule.dart';
import 'package:namaa/core/onboarding/logic/onboarding_cubit.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft.dart';
import 'package:namaa/core/onboarding/stage/hidden_text_field.dart';

/// Stands before the digits in the field of a phone, whose keyboard says
/// nothing about Backspace in an empty field. Losing it is that Backspace.
const emptyMark = '\u200B';

/// The three boxes of the birth date and the button of their step: what they
/// hold, their focus and their keys. The page owns it and disposes it.
class DateInputs {
  DateInputs(this._cubit, this._context) {
    for (final MapEntry(key: box, value: input) in inputs.entries) {
      input.focus
        ..addListener(() => _focusChanged(box))
        ..onKeyEvent = (_, event) => _key(box, event);
    }
  }

  /// The birth date gets the focus on both devices, once its boxes have come.
  static const _toDate = Duration(milliseconds: 420);

  final OnboardingCubit _cubit;

  /// Of the page.
  final BuildContext _context;
  final Map<DateBox, StepInput> inputs = stepInputs(DateBox.values);
  final button = FocusNode(debugLabel: 'main button');
  Timer? _focusing;

  void dispose() {
    stop();
    disposeInputs(inputs.values);
    button.dispose();
  }

  /// No focus is given any more.
  void stop() => _focusing?.cancel();

  /// The boxes of the date hold what the draft does.
  void mirror() {
    final draft = _cubit.state.draft;
    if (draft == null) return;
    final mark = NamaaDevice.isMobile(_context) ? emptyMark : '';
    for (final MapEntry(key: box, value: input) in inputs.entries) {
      final text = '$mark${draft.textOf(box)}';
      if (input.text.text != text) {
        input.text.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
      }
    }
  }

  void focusSoon() {
    stop();
    if (MediaQuery.disableAnimationsOf(_context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _focusEmpty());
    } else {
      _focusing = Timer(_toDate, _focusEmpty);
    }
  }

  /// The first empty box, or else the year.
  void _focusEmpty() {
    final draft = _cubit.state.draft;
    if (!_context.mounted || draft?.step != OnboardingStep.birthDate) return;
    if (inputs.values.any((input) => input.focus.hasFocus)) return;
    final empty = DateBox.values.firstWhere(
      (box) => draft!.textOf(box).isEmpty,
      orElse: () => DateBox.year,
    );
    _focus(empty);
  }

  void _focus(DateBox box) => inputs[box]!.focus.requestFocus();

  void _focusChanged(DateBox box) {
    if (!_context.mounted || inputs[box]!.focus.hasFocus) return;
    _cubit.leaveBox(box);
    mirror();
    // After the focus has landed where it goes.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_context.mounted ||
          inputs.values.any((input) => input.focus.hasFocus)) {
        return;
      }
      _cubit.leaveDate();
    });
  }

  void written(DateBox box, String raw) {
    final draft = _cubit.state.draft;
    if (draft == null) return;
    // The mark itself was rubbed out: Backspace in an empty box.
    if (NamaaDevice.isMobile(_context) &&
        raw.isEmpty &&
        draft.textOf(box).isEmpty) {
      mirror();
      if (box != DateBox.day) _focus(DateBox.values[box.index - 1]);
      return;
    }
    final next = _cubit.writeDate(box, raw.replaceAll(emptyMark, ''));
    mirror();
    if (next != null) _focus(next);
  }

  KeyEventResult _key(DateBox box, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final left = key == LogicalKeyboardKey.arrowLeft;
    if (left || key == LogicalKeyboardKey.arrowRight) {
      // The box on that side.
      final rtl = Directionality.of(_context) == TextDirection.rtl;
      final to = box.index + (left == rtl ? 1 : -1);
      if (to >= 0 && to < DateBox.values.length) _focus(DateBox.values[to]);
      return KeyEventResult.handled;
    }
    // A phone tells it by the mark that goes.
    if (key == LogicalKeyboardKey.backspace &&
        !NamaaDevice.isMobile(_context) &&
        inputs[box]!.text.text.isEmpty) {
      if (box != DateBox.day) _focus(DateBox.values[box.index - 1]);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (event is KeyDownEvent) finish();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// The key of the keyboard of a phone: on to the next box, or the button.
  void submitted(DateBox box) {
    if (box == DateBox.year) {
      finish();
    } else {
      _focus(DateBox.values[box.index + 1]);
    }
  }

  void clear() {
    _cubit.clearDate();
    mirror();
    _focus(DateBox.day);
  }

  void finish() {
    final box = _cubit.submit();
    if (box != null) {
      _focus(box);
    } else if (_cubit.state.locked) {
      stop();
      FocusManager.instance.primaryFocus?.unfocus();
    }
  }
}
