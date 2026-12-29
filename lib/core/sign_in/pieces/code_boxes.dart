import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_field.dart';
import 'package:namaa/core/sign_in/logic/sign_in_cubit.dart';
import 'package:namaa/core/sign_in/logic/sign_in_state.dart';
import 'package:namaa/core/sign_in/pieces/take_focus.dart';
import 'package:namaa/core/sign_in/stage/account_plan.dart';
import 'package:namaa/l10n/namaa_strings.dart';

/// Writes what is typed or pasted as the digits of a code: Arabic and Persian
/// ones too, and nothing else.
class CodeFormatter extends TextInputFormatter {
  const CodeFormatter({this.locked});

  /// Nothing changes while this says so. A read only field would put the
  /// keyboard of the phone away.
  final bool Function()? locked;

  static String _digits(String text) =>
      namaaWesternDigits(text).replaceAll(RegExp('[^0-9]'), '');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (locked?.call() ?? false) return oldValue;
    const length = SignInCubit.codeLength;
    final before = oldValue.text, after = newValue.text;
    // What came in: between the start and the end that both have.
    var start = 0;
    while (start < before.length &&
        start < after.length &&
        before[start] == after[start]) {
      start++;
    }
    var end = 0;
    while (end < before.length - start &&
        end < after.length - start &&
        before[before.length - 1 - end] == after[after.length - 1 - end]) {
      end++;
    }
    final came = _digits(after.substring(start, after.length - end));
    // A whole code takes the place of what was there.
    var text = came.length >= length ? came : _digits(after);
    if (text.length > length) text = text.substring(0, length);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// The six boxes of the code, under one field that cannot be seen, which takes
/// the keyboard, the paste and the code that the phone fills in.
class CodeBoxes extends StatefulWidget {
  const CodeBoxes({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.plan,
    required this.message,
    required this.slow,
    required this.accepted,
    required this.refusals,
    required this.resends,
    required this.onTyped,
    required this.onGathered,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final AccountPlan plan;
  final CodeMessage message;

  /// The check has taken long enough to show.
  final bool slow;
  final bool accepted;
  final int refusals;
  final int resends;
  final void Function(String digits, {required bool grew}) onTyped;

  /// The boxes have become one drop, whose middle is here in the window.
  final ValueChanged<Offset> onGathered;

  @override
  State<CodeBoxes> createState() => _CodeBoxesState();
}

class _CodeBoxesState extends State<CodeBoxes> with TickerProviderStateMixin {
  static const int _count = SignInCubit.codeLength;

  /// The screen takes the focus after this long.
  static const _opens = Duration(milliseconds: 500);

  /// A wrong code: the row shakes, the digits fall, and the boxes empty.
  static const double _shakes = 480, _falls = 600, _empties = 820;

  /// The boxes gather into the drop, the farthest ones last.
  static const double _gathers = 480, _wave = 24, _gathered = 560;

  /// Each box of the check starts this long after the one before.
  static const double _next = 80, _cycle = 900;

  late final _wrong = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _empties.toInt()),
  );
  late final _drop = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _gathered.toInt()),
  );
  late final _checking = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _cycle.toInt()),
  );
  late final _caret = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  Timer? _focusing;
  int _written = 0;
  bool _still = false;

  @override
  void initState() {
    super.initState();
    _written = widget.controller.text.length;
    widget.controller.addListener(_atTheEnd);
    widget.focusNode.addListener(_redraw);
    _focusing = Timer(
      _opens,
      () => takeFocus(widget.focusNode, wanted: () => mounted),
    );
    _wrong.addStatusListener((status) {
      if (status.isCompleted) _empty();
    });
    _drop.addStatusListener((status) {
      if (!status.isCompleted || !mounted) return;
      final row = context.findRenderObject()! as RenderBox;
      widget.onGathered(row.localToGlobal(row.size.center(Offset.zero)));
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    _blink();
  }

  @override
  void didUpdateWidget(CodeBoxes old) {
    super.didUpdateWidget(old);
    final bad =
        widget.message == CodeMessage.wrong ||
        widget.message == CodeMessage.expired;
    if (widget.refusals != old.refusals && bad) {
      _still ? _empty() : unawaited(_wrong.forward(from: 0));
    }
    if (widget.resends != old.resends) {
      _empty();
    }
    final checks =
        widget.message == CodeMessage.checking && widget.slow && !_still;
    if (checks && !_checking.isAnimating) {
      unawaited(_checking.repeat());
    } else if (!checks) {
      _checking
        ..stop()
        ..value = 0;
    }
    if (widget.accepted && !old.accepted && !_still) {
      unawaited(_drop.forward());
    }
    _blink();
  }

  @override
  void dispose() {
    _focusing?.cancel();
    widget.controller.removeListener(_atTheEnd);
    widget.focusNode.removeListener(_redraw);
    _wrong.dispose();
    _drop.dispose();
    _checking.dispose();
    _caret.dispose();
    super.dispose();
  }

  /// The boxes are empty again, and the first one waits.
  void _empty() {
    _written = 0;
    widget.controller.clear();
    widget.focusNode.requestFocus();
  }

  /// The caret is not moved: the next digit always goes after the last.
  void _atTheEnd() {
    final text = widget.controller.text;
    final end = TextSelection.collapsed(offset: text.length);
    if (widget.controller.selection != end) {
      widget.controller.selection = end;
    }
    _redraw();
  }

  void _redraw() {
    if (!mounted) return;
    setState(() {});
    _blink();
  }

  bool get _waits =>
      widget.focusNode.hasFocus &&
      widget.controller.text.length < _count &&
      !widget.accepted;

  void _blink() {
    if (!_waits || _still) {
      _caret
        ..stop()
        ..value = 0;
    } else if (!_caret.isAnimating) {
      unawaited(_caret.repeat());
    }
  }

  void _changed(String text) {
    final grew = text.length > _written;
    _written = text.length;
    widget.onTyped(text, grew: grew);
  }

  bool get _locked =>
      _wrong.isAnimating ||
      widget.message == CodeMessage.checking ||
      widget.accepted;

  /// How far to the side the row is, while it shakes.
  double get _side {
    if (!_wrong.isAnimating) return 0;
    final t = _wrong.value * _empties / _shakes;
    if (t >= 1) return 0;
    const stops = [0.0, -10.0, 8.0, -5.0, 3.0, 0.0];
    final at = t * (stops.length - 1);
    final i = at.floor();
    return lerpDouble(stops[i], stops[i + 1], at - i)!;
  }

  /// How far up a box is, while the code is checked.
  double _up(int box) {
    if (!_checking.isAnimating) return 0;
    final since =
        (_checking.lastElapsedDuration?.inMicroseconds ?? 0) / 1000 -
        _next * box;
    if (since < 0) return 0;
    final t = since % _cycle / _cycle;
    const ease = Curves.easeInOut;
    if (t < 0.3) return -6 * ease.transform(t / 0.3);
    if (t < 0.6) return -6 * (1 - ease.transform((t - 0.3) / 0.3));
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    return SizedBox(
      height: plan.codeHeight,
      child: LayoutBuilder(
        builder: (context, room) {
          final gap = plan.codeGap, middle = plan.codeMiddle;
          final gaps = gap * (_count - 1) + middle;
          final width = math.min(
            plan.codeWidth,
            (room.maxWidth - gaps) / _count,
          );
          final start = (room.maxWidth - width * _count - gaps) / 2;
          Rect box(int i) => Rect.fromLTWH(
            start + i * (width + gap) + (i >= _count / 2 ? middle : 0),
            0,
            width,
            plan.codeHeight,
          );
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: ExcludeSemantics(
                  child: AnimatedBuilder(
                    animation: Listenable.merge([
                      _wrong,
                      _drop,
                      _checking,
                      _caret,
                    ]),
                    builder: (context, _) => Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // The plant draws the drop from here on.
                        if (!_drop.isCompleted)
                          for (var i = 0; i < _count; i++)
                            _box(context, i, box(i), room.maxWidth),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned.fill(child: _field(context)),
            ],
          );
        },
      ),
    );
  }

  Widget _box(BuildContext context, int i, Rect place, double row) {
    final plan = widget.plan;
    final colors = NamaaColors.of(context);
    final text = widget.controller.text;
    final digit = i < text.length ? text[i] : null;
    final bad =
        widget.message == CodeMessage.wrong ||
        widget.message == CodeMessage.expired;
    final current = _waits && i == text.length;

    // On the way into the drop.
    final since =
        _drop.value * _gathered - (i - (_count - 1) / 2).abs() * _wave;
    final gathering = _drop.value > 0;
    final g = gathering
        ? NamaaMotion.easeMorph.transform((since / _gathers).clamp(0.0, 1.0))
        : 0.0;

    // On the way out, after a wrong code.
    final falls = _wrong.isAnimating
        ? ((_wrong.value * _empties - _falls) /
                  NamaaMotion.fastExit.inMilliseconds)
              .clamp(0.0, 1.0)
        : 0.0;
    final gone = gathering
        ? (since / NamaaMotion.fastExit.inMilliseconds).clamp(0.0, 1.0)
        : falls;

    final rect = Rect.lerp(
      place.shift(Offset(_side, _up(i))),
      Rect.fromCenter(
        center: Offset(row / 2, plan.codeHeight / 2),
        width: 14,
        height: 18,
      ),
      g,
    )!;
    final decoration = BoxDecoration(
      color: Color.lerp(colors.card, colors.text, g),
      borderRadius: BorderRadius.lerp(
        BorderRadius.circular(plan.codeRadius),
        const BorderRadius.all(Radius.elliptical(7, 9)),
        g,
      ),
      border: Border.all(
        color: gathering
            ? Color.lerp(colors.line, colors.text, g)!
            : bad
            ? colors.danger
            : current
            ? colors.text
            : colors.line,
        width: !gathering && (bad || current)
            ? NamaaLine.active
            : NamaaLine.border,
      ),
    );
    final Widget? inside = digit != null
        ? Opacity(
            opacity: 1 - gone,
            child: Transform.translate(
              offset: Offset(0, 8 * falls),
              child: _Digit(digit, key: ValueKey('$i$digit'), plan: plan),
            ),
          )
        : current && _caret.value < 0.5
        ? SizedBox(
            key: const Key('code_caret'),
            width: 2,
            height: plan.codeCaret,
            child: ColoredBox(color: colors.text),
          )
        : null;
    final content = Center(child: inside);
    return Positioned.fromRect(
      key: ValueKey(i),
      rect: rect,
      child: gathering
          ? DecoratedBox(
              key: Key('code_box_$i'),
              decoration: decoration,
              child: content,
            )
          : AnimatedContainer(
              key: Key('code_box_$i'),
              duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
              decoration: decoration,
              child: content,
            ),
    );
  }

  Widget _field(BuildContext context) {
    const hidden = Color(0x00000000);
    return TextSelectionTheme(
      data: const TextSelectionThemeData(
        cursorColor: hidden,
        selectionColor: hidden,
        selectionHandleColor: hidden,
      ),
      child: Semantics(
        label: NamaaStrings.of(context).codeLabel,
        child: TextField(
          key: const Key('field_code'),
          controller: widget.controller,
          focusNode: widget.focusNode,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.oneTimeCode],
          autocorrect: false,
          enableSuggestions: false,
          expands: true,
          maxLines: null,
          showCursor: false,
          cursorColor: hidden,
          textDirection: TextDirection.ltr,
          style: const TextStyle(color: hidden, fontSize: 16),
          decoration: const InputDecoration(
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            isCollapsed: true,
            contentPadding: EdgeInsets.zero,
          ),
          // A press outside keeps the keyboard of the code.
          onTapOutside: (_) {},
          inputFormatters: [CodeFormatter(locked: () => _locked)],
          onChanged: _changed,
        ),
      ),
    );
  }
}

/// A digit that has just been written rises into its box.
class _Digit extends StatelessWidget {
  const _Digit(this.digit, {super.key, required this.plan});

  final String digit;
  final AccountPlan plan;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
    curve: NamaaMotion.easeEnter,
    child: Text(
      digit,
      // The box does not grow with the letters of the system.
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
      style: TextStyle(
        fontFamily: NamaaText.family,
        fontSize: plan.codeDigit,
        height: 1,
        fontWeight: FontWeight.w500,
        color: NamaaColors.of(context).text,
      ),
    ),
    builder: (context, t, child) => Transform.translate(
      offset: Offset(0, 10 * (1 - t)),
      child: Transform.scale(scale: 0.6 + 0.4 * t, child: child),
    ),
  );
}
