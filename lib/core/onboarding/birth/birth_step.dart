import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_date_text.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/core/onboarding/birth/birth_plan.dart';
import 'package:namaa/core/onboarding/birth/date_inputs.dart';
import 'package:namaa/core/onboarding/logic/birth_date_rule.dart';
import 'package:namaa/core/onboarding/logic/onboarding_state.dart';
import 'package:namaa/core/onboarding/stage/hidden_text_field.dart';
import 'package:namaa/core/onboarding/stage/onboarding_plan.dart';
import 'package:namaa/core/onboarding/stage/onboarding_type.dart';
import 'package:namaa/core/onboarding/stage/step_pieces.dart';
import 'package:namaa/core/onboarding/stage/word_marks.dart';
import 'package:namaa/core/onboarding/stretch_shape.dart';
import 'package:namaa/core/onboarding/stretch_word.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// The name of [box], under it and for the screen reader.
String dateLabel(DateBox box, NamaaStrings strings) => switch (box) {
  DateBox.day => strings.onboardingBirthDay,
  DateBox.month => strings.onboardingBirthMonth,
  DateBox.year => strings.onboardingBirthYear,
};

/// What is said under the date in place of the usual line, or null. [notice] is
/// how something is written, which is not an error.
({String text, bool notice})? dateMessage(
  BuildContext context,
  OnboardingState state,
) {
  final strings = NamaaStrings.of(context);
  if (state.yearNotice) {
    return (text: strings.onboardingBirthYearDigits, notice: true);
  }
  final error = state.dateError;
  if (error == null) return null;
  final text = switch (error) {
    DateState.noSuchDay => _noSuchDay(context, state),
    DateState.noYear => strings.onboardingBirthYearMissing,
    DateState.incomplete => strings.onboardingBirthNotComplete,
    DateState.outOfRange => strings.onboardingBirthNotRight,
    DateState.empty || DateState.fine => null,
  };
  return text == null ? null : (text: text, notice: false);
}

String? _noSuchDay(BuildContext context, OnboardingState state) {
  final strings = NamaaStrings.of(context);
  final draft = state.draft!;
  final day = int.tryParse(draft.day);
  final month = int.tryParse(draft.month);
  if (day == null || month == null || month < 1 || month > 12) return null;
  final name = namaaMonthName(context, month);
  // Which months need the year does not depend on what day it is.
  return checkBirthDate(draft.date, DateTime.now()).saysYear
      ? strings.onboardingBirthNoSuchDayInYear(name, draft.year, '$day')
      : strings.onboardingBirthNoSuchDay(name, '$day');
}

/// The room of the clear button beside the line under the date.
const double _clear = 44, _clearRoom = _clear + NamaaSpace.s2;

/// The places of the date for the window of [page], with the small words as
/// high as the text size of the user makes them.
BirthPlan birthPlanOf(
  BuildContext context,
  OnboardingPlan page,
  OnboardingState state,
) {
  final strings = NamaaStrings.of(context);
  final mobile = page.mobile;
  final wide = page.width - page.side * 2;
  final style = OnboardingText.label(mobile: mobile);
  final message = dateMessage(context, state);
  return BirthPlan(
    page,
    // The message of a failed saving, with 12 above it.
    news: mobile && state.save == SaveState.failed
        ? textHeight(context, strings.commonUnexpected, style, wide - 28) + 12
        : 0,
    safeBottom: MediaQuery.viewPaddingOf(context).bottom,
    heights: (
      question: textHeight(
        context,
        strings.onboardingBirthTitle,
        OnboardingText.nextQuestion,
        wide,
      ),
      label: math.max(
        mobile ? 22.0 : 24.0,
        textHeight(context, strings.onboardingBirthDay, style, wide),
      ),
      helper: math.max(
        _clear,
        textHeight(
          context,
          message?.text ??
              '${strings.onboardingBirthOptional} ${strings.onboardingBirthWhy}',
          style,
          wide - _clearRoom,
        ),
      ),
      button: page.button.height,
    ),
  );
}

/// A refused digit in the air.
typedef _Flight = ({Key key, String letter, Offset at, double size});

/// The last step: the three boxes of the birth date with their big digits, the
/// line under them, and the button that saves.
class BirthStep extends StatefulWidget {
  const BirthStep({
    super.key,
    required this.plan,
    required this.state,
    required this.shown,
    required this.turn,
    required this.dates,
  });

  final BirthPlan plan;
  final OnboardingState state;
  final bool shown;

  /// Grows each time the step is come into.
  final int turn;
  final DateInputs dates;

  @override
  State<BirthStep> createState() => _BirthStepState();
}

class _BirthStepState extends State<BirthStep> with TickerProviderStateMixin {
  /// The question comes after the chosen word has gone, and the rest after it.
  static const _questionAfter = Duration(milliseconds: 40);
  static const _datesAfter = Duration(milliseconds: 90);
  static const _lineAfter = Duration(milliseconds: 140);
  static const _buttonAfter = Duration(milliseconds: 190);

  late final _month = StretchController(vsync: this);
  bool _monthShown = false;
  Object? _monthAround;

  /// Grows each time a box refuses.
  final Map<DateBox, int> _refusals = {
    for (final box in DateBox.values) box: 0,
  };
  final List<_Flight> _flights = [];
  DateBox? _hovered;

  @override
  void initState() {
    super.initState();
    for (final input in widget.dates.inputs.values) {
      input.focus.addListener(_redraw);
    }
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(BirthStep old) {
    super.didUpdateWidget(old);
    final before = old.state, now = widget.state;
    if (now.dateShakes > before.dateShakes ||
        (now.save == SaveState.failed && before.save != SaveState.failed)) {
      NamaaHaptics.error(context);
    }
    final refusal = now.refusal;
    if (refusal == null || refusal.plays == before.refusal?.plays) return;
    NamaaHaptics.tick(context);
    _refusals[refusal.box] = _refusals[refusal.box]! + 1;
    if (MediaQuery.disableAnimationsOf(context)) return;
    final box = widget.plan.boxes[refusal.box]!;
    final size = widget.plan.digit * 0.6;
    _flights.add((
      key: UniqueKey(),
      letter: refusal.refused.characters.take(3).toString(),
      at: box.topLeft + Offset(size, size),
      size: size,
    ));
  }

  @override
  void dispose() {
    for (final input in widget.dates.inputs.values) {
      input.focus.removeListener(_redraw);
    }
    _month.dispose();
    super.dispose();
  }

  /// On the computer a month that was left shows as its name, which starts as
  /// wide as it is written and stretches over its box.
  bool _placeMonth(NamaaStrings strings) {
    final plan = widget.plan;
    final month = int.tryParse(widget.state.draft!.month) ?? 0;
    final shown =
        !plan.page.mobile &&
        widget.shown &&
        month >= 1 &&
        month <= 12 &&
        !widget.dates.inputs[DateBox.month]!.focus.hasFocus;
    if (!shown) return _monthShown = false;
    final latin = strings.localeName.startsWith('en');
    final name = namaaMonthName(context, month, short: true);
    _month.still = MediaQuery.disableAnimationsOf(context);
    final box = plan.boxes[DateBox.month]!;
    final around = (plan.page.width, plan.page.visible, latin, name);
    final fresh = !_monthShown || around != _monthAround;
    _monthShown = true;
    _monthAround = around;
    _month.setText(name);
    final shape = _month.shape;
    final fit = fitWord(
      natural: shape.natural,
      stretches: shape.stretches,
      room: box.width - 12,
      maxSize: plan.digit,
      grow: 1,
    );
    final middle = Offset(
      !plan.page.rtl && !shape.stretches
          ? box.left + fit.width / 2 + 4
          : box.center.dx,
      // The baseline of the digits, which the word is a quarter under.
      box.center.dy + plan.digit * 0.1,
    );
    StretchRoom room(double width) =>
        StretchRoom(middle: middle, width: width, maxSize: plan.digit, grow: 1);
    if (fresh) {
      _month.fitInto(
        room(math.min(shape.natural * plan.digit, box.width - 12)),
        now: true,
      );
    }
    _month.fitInto(room(box.width - 12));
    return true;
  }

  Widget _rise(Duration delay, Widget child) =>
      Rise(turn: widget.turn, delay: delay, child: child);

  /// Fades after the saving, before what comes next.
  Widget _leaves(Widget child) => Positioned.fill(
    child: AnimatedOpacity(
      opacity: widget.state.leaving ? 0 : 1,
      duration: NamaaMotion.of(context, NamaaMotion.fastExit),
      child: child,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final strings = NamaaStrings.of(context);
    final plan = widget.plan;
    final month = _placeMonth(strings);
    return StepLayer(
      shown: widget.shown,
      fadesIn: true,
      child: FocusTraversalGroup(
        policy: OrderedTraversalPolicy(),
        child: Stack(
          children: [
            _leaves(
              Stack(
                children: [
                  Positioned(
                    left: plan.page.side,
                    right: plan.page.side,
                    top: plan.questionTop,
                    child: NextQuestion(
                      key: const Key('birth_question'),
                      words: strings.onboardingBirthTitle,
                      mobile: plan.page.mobile,
                      turn: widget.turn,
                      delay: _questionAfter,
                    ),
                  ),
                  Positioned.fill(
                    child: _rise(
                      _datesAfter,
                      Shake(
                        plays: widget.state.dateShakes,
                        swings: const [-6, 5, -3, 1.5],
                        child: Stack(
                          children: [
                            for (final box in DateBox.values) ...[
                              _digits(box, hidden: month),
                              _label(box, strings),
                              _field(box, strings),
                            ],
                            if (month)
                              Positioned.fill(
                                key: const Key('month_name'),
                                child: IgnorePointer(
                                  child: StretchWord(controller: _month),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  _line(strings),
                ],
              ),
            ),
            _button(strings),
            if (widget.state.save == SaveState.failed) _news(strings),
            for (final flight in _flights)
              FlyingLetter(
                key: flight.key,
                letter: flight.letter,
                at: flight.at,
                direction: 1,
                size: flight.size,
                onDone: () {
                  if (mounted) setState(() => _flights.remove(flight));
                },
              ),
          ],
        ),
      ),
    );
  }

  /// The big digits of one box with its line. With the name of the month over
  /// them, the month's are not drawn.
  Widget _digits(DateBox box, {required bool hidden}) {
    final colors = NamaaColors.of(context);
    final plan = widget.plan;
    final at = plan.boxes[box]!;
    final text = widget.state.draft!.textOf(box);
    final focused = widget.dates.inputs[box]!.focus.hasFocus;
    final wrong = widget.state.dateError != null;
    final line = wrong
        ? colors.danger
        : focused
        ? colors.text
        : _hovered == box
        ? colors.text2
        : StretchInk.faint.of(colors);
    final width = wrong || focused ? 3.0 : 2.0;
    final size = plan.digit;
    return Positioned.fromRect(
      rect: at,
      child: ExcludeSemantics(
        child: Shake(
          plays: _refusals[box]!,
          swings: const [-5, 4, -2],
          duration: const Duration(milliseconds: 360),
          child: Stack(
            key: Key('box_${box.name}'),
            fit: StackFit.expand,
            children: [
              if (!(hidden && box == DateBox.month))
                Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      textDirection: TextDirection.ltr,
                      children: [
                        Text(
                          text,
                          key: Key('digits_${box.name}'),
                          textDirection: TextDirection.ltr,
                          textScaler: TextScaler.noScaling,
                          style: NamaaText.display.copyWith(
                            fontSize: size,
                            height: 1,
                            color: colors.text,
                          ),
                        ),
                        if (focused) ...[
                          SizedBox(width: size * 0.05),
                          _Cursor(
                            key: Key('cursor_${box.name}'),
                            height: size * 0.72,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              Align(
                alignment: Alignment.bottomCenter,
                child: AnimatedContainer(
                  key: Key('underline_${box.name}'),
                  duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
                  height: width,
                  width: at.width,
                  color: line,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(DateBox box, NamaaStrings strings) {
    final plan = widget.plan;
    final at = plan.labels[box]!;
    return Positioned(
      left: at.left,
      width: at.width,
      top: at.top,
      child: ExcludeSemantics(
        child: Text(
          dateLabel(box, strings),
          key: Key('label_${box.name}'),
          textAlign: plan.page.mobile ? TextAlign.center : TextAlign.start,
          style: OnboardingText.label(mobile: plan.page.mobile)
              .copyWith(color: NamaaColors.of(context).text2),
        ),
      ),
    );
  }

  /// The box and its name are pressed as one.
  Widget _field(DateBox box, NamaaStrings strings) {
    final plan = widget.plan;
    final input = widget.dates.inputs[box]!;
    return Positioned.fromRect(
      rect: plan.boxes[box]!.expandToInclude(plan.labels[box]!),
      child: FocusTraversalOrder(
        order: NumericFocusOrder(1.0 + box.index),
        child: Semantics(
          sortKey: OrdinalSortKey(3.0 + box.index),
          child: MouseRegion(
            onEnter: (_) => setState(() => _hovered = box),
            onExit: (_) => setState(() => _hovered = null),
            child: HiddenTextField(
              key: Key('field_${box.name}'),
              controller: input.text,
              focusNode: input.focus,
              label: dateLabel(box, strings),
              hint:
                  dateMessage(context, widget.state)?.text ??
                  strings.onboardingBirthOptional,
              locked: widget.state.locked,
              textDirection: TextDirection.ltr,
              keyboardType: TextInputType.number,
              autofillHint: switch (box) {
                DateBox.day => AutofillHints.birthdayDay,
                DateBox.month => AutofillHints.birthdayMonth,
                DateBox.year => AutofillHints.birthdayYear,
              },
              action: box == DateBox.year
                  ? TextInputAction.done
                  : TextInputAction.next,
              onChanged: (raw) => widget.dates.written(box, raw),
              onSubmitted: () => widget.dates.submitted(box),
            ),
          ),
        ),
      ),
    );
  }

  /// Why the date is asked, or what is wrong with it, and the clear button.
  Widget _line(NamaaStrings strings) {
    final colors = NamaaColors.of(context);
    final plan = widget.plan;
    final mobile = plan.page.mobile;
    final draft = widget.state.draft!;
    final written = '${draft.day}${draft.month}${draft.year}'.isNotEmpty;
    final style = OnboardingText.label(mobile: mobile);
    final message = dateMessage(context, widget.state);
    final color = message?.notice ?? true ? colors.text : colors.danger;
    final words = message == null
        ? Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: strings.onboardingBirthOptional,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                TextSpan(text: ' ${strings.onboardingBirthWhy}'),
              ],
            ),
            key: const Key('birth_why'),
            textAlign: mobile ? TextAlign.center : TextAlign.start,
            style: style.copyWith(color: colors.text2),
          )
        : StepMessage(
            key: ValueKey(message.text),
            icon: message.notice
                ? PhosphorIconsLight.info
                : PhosphorIconsLight.warningCircle,
            text: message.text,
            style: style,
            color: color,
          );
    // On a phone the button reaches 48 and shows 44, and the words with it sit
    // a little to the end of the middle.
    final touch = mobile ? NamaaMobile.touch : _clear;
    final over = (touch - _clear) / 2;
    return PositionedDirectional(
      start: plan.page.side,
      end: plan.page.side - (mobile && written ? _clear / 2 + over : 0),
      top: plan.helper.top - over,
      height: plan.helper.height + over * 2,
      child: _rise(
        _lineAfter,
        Semantics(
          sortKey: const OrdinalSortKey(6),
          explicitChildNodes: true,
          child: Row(
            key: const Key('birth_line'),
            mainAxisAlignment: mobile
                ? MainAxisAlignment.center
                : MainAxisAlignment.start,
            spacing: NamaaSpace.s1 - over,
            children: [
              Flexible(child: words),
              if (written)
                FocusTraversalOrder(
                  order: const NumericFocusOrder(4),
                  // While the answers are saved it takes nothing, and looks
                  // the same: without a function it would look disabled.
                  child: IgnorePointer(
                    ignoring: widget.state.locked,
                    child: NamaaIconButton(
                      key: const Key('clear_button'),
                      label: strings.onboardingBirthClear,
                      onPressed: widget.state.locked
                          ? () {}
                          : widget.dates.clear,
                      kind: NamaaButtonKind.text,
                      style: NamaaStyle(
                        height: _clear,
                        corners: BorderRadius.circular(_clear / 2),
                        iconSize: messageIcon,
                        textColor: colors.text2,
                      ),
                      icon: const NamaaIcon(PhosphorIconsLight.x),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// The saving failed: over the button, and on the computer at the start of
  /// its row.
  Widget _news(NamaaStrings strings) {
    final colors = NamaaColors.of(context);
    final plan = widget.plan;
    final mobile = plan.page.mobile;
    final news = Semantics(
      key: const Key('save_news'),
      liveRegion: true,
      sortKey: const OrdinalSortKey(7),
      child: Rise(
        from: 0,
        duration: NamaaMotion.fastEnter,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: NamaaSpace.s2,
          children: [
            NamaaIcon(
              PhosphorIconsLight.warningCircle,
              size: messageIcon,
              color: colors.danger,
            ),
            Flexible(
              child: Text(
                strings.commonUnexpected,
                style: OnboardingText.label(mobile: mobile)
                    .copyWith(color: colors.danger),
              ),
            ),
          ],
        ),
      ),
    );
    return mobile
        ? Positioned(
            left: plan.page.side,
            right: plan.page.side,
            bottom: plan.height - plan.button.top + NamaaSpace.s4,
            child: Center(child: news),
          )
        : PositionedDirectional(
            start: plan.page.side,
            // The button and its key are at the other end of the row.
            end: plan.page.side + plan.button.width + 100,
            top: plan.button.top,
            height: plan.button.height,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: news,
            ),
          );
  }

  Widget _button(NamaaStrings strings) {
    final plan = widget.plan;
    final page = plan.page;
    final mobile = page.mobile;
    final button = plan.button;
    final main = Semantics(
      sortKey: const OrdinalSortKey(8),
      child: FocusTraversalOrder(
        order: const NumericFocusOrder(5),
        child: NamaaButton(
          key: const Key('finish_button'),
          label: strings.onboardingMainButton,
          onPressed: widget.dates.finish,
          focusNode: widget.dates.button,
          expand: mobile,
          work: NamaaWork.other,
          busyLabel: strings.saving,
          doneLabel: strings.onboardingMainButtonDone,
          status: switch (widget.state.save) {
            SaveState.slow => NamaaButtonStatus.busy,
            SaveState.saved => NamaaButtonStatus.done,
            _ => NamaaButtonStatus.idle,
          },
          // The design has no vibration for this saving.
          haptic: false,
          style: stepButtonStyle(page, button.height),
        ),
      ),
    );
    return placeStepButton(
      page,
      button,
      rise: (child) => _rise(_buttonAfter, child),
      button: main,
    );
  }
}

/// The cursor after the digits of the box that has the focus.
class _Cursor extends StatelessWidget {
  const _Cursor({super.key, required this.height});

  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 3,
    height: height,
    child: Blinking(
      builder: (context, shown) => ValueListenableBuilder(
        valueListenable: shown,
        builder: (context, shown, _) => shown
            ? DecoratedBox(
                decoration: BoxDecoration(
                  color: NamaaColors.of(context).text,
                  borderRadius: BorderRadius.circular(2),
                ),
              )
            : const SizedBox.shrink(),
      ),
    ),
  );
}
