import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/foundation/account/password_rule.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// What a new password needs, and what of it is there. A field shows it through
/// its `newPassword`.
class NamaaPasswordRules extends StatefulWidget {
  const NamaaPasswordRules({
    super.key,
    required this.met,
    required this.letters,
    this.missing = false,
    this.style,
  });

  final Set<PasswordRule> met;

  /// How many characters were written, so that each one holds back the reading.
  final int letters;

  /// What is not met was asked for, and shows as missing.
  final bool missing;

  /// Added to the approved text style.
  final TextStyle? style;

  @override
  State<NamaaPasswordRules> createState() => _NamaaPasswordRulesState();
}

class _NamaaPasswordRulesState extends State<NamaaPasswordRules> {
  static const double _mark = NamaaIconSize.xs;

  /// How far the line may stick out at its end, over the padding there.
  static const double _over = NamaaSpace.s2;

  Timer? _waiting;

  /// What a screen reader reads out by itself.
  String _said = '';

  @override
  void initState() {
    super.initState();
    // Back in the place of an error, with something written.
    if (widget.met.isNotEmpty) _wait();
  }

  @override
  void didUpdateWidget(NamaaPasswordRules old) {
    super.didUpdateWidget(old);
    if (old.letters == widget.letters &&
        old.missing == widget.missing &&
        setEquals(old.met, widget.met)) {
      return;
    }
    _wait();
  }

  void _wait() {
    _waiting?.cancel();
    _waiting = Timer(NamaaTiming.rulesRead, _say);
  }

  @override
  void dispose() {
    _waiting?.cancel();
    super.dispose();
  }

  void _say() {
    final strings = NamaaStrings.of(context);
    final said = widget.met.isEmpty && !widget.missing
        ? ''
        : [for (final rule in PasswordRule.values) _state(strings, rule)]
              .join('. ');
    if (said != _said) setState(() => _said = said);
  }

  String _word(NamaaStrings strings, PasswordRule rule) => switch (rule) {
    PasswordRule.length => strings.passwordRuleLength,
    PasswordRule.number => strings.passwordRuleNumber,
    PasswordRule.symbol => strings.passwordRuleSymbol,
  };

  String _state(NamaaStrings strings, PasswordRule rule) {
    final word = _word(strings, rule);
    if (widget.met.contains(rule)) return strings.passwordRuleMet(word);
    return widget.missing
        ? strings.passwordRuleMissing(word)
        : strings.passwordRuleNotMet(word);
  }

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final strings = NamaaStrings.of(context);
    final style = DefaultTextStyle.of(context).style
        .merge(mobile ? NamaaText.small : NamaaText.note)
        .merge(widget.style);
    final scaler = MediaQuery.textScalerOf(context);
    final line = scaler.scale(style.fontSize! * style.height!);
    final direction = Directionality.of(context);
    var words = 0.0;
    for (final rule in PasswordRule.values) {
      final painter = TextPainter(
        text: TextSpan(text: _word(strings, rule), style: style),
        textDirection: direction,
        textScaler: scaler,
        locale: Localizations.maybeLocaleOf(context),
        maxLines: 1,
      )..layout();
      words += painter.width + _mark + NamaaSpace.s1;
      painter.dispose();
    }
    final gap = mobile ? NamaaSpace.s3 : NamaaSpace.s4;
    final between = PasswordRule.values.length - 1;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      liveRegion: true,
      label: _said,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final room = constraints.maxWidth;
          final wide = words + gap * between <= room;
          final sticks =
              !wide && words + NamaaSpace.s2 * between <= room + _over;
          // The same tree in all three, so the marks keep moving.
          return OverflowBox(
            maxWidth: sticks ? room + _over : room,
            alignment: AlignmentDirectional.topStart,
            fit: OverflowBoxFit.deferToChild,
            child: Wrap(
              spacing: wide ? gap : NamaaSpace.s2,
              children: [
                for (final rule in PasswordRule.values)
                  _rule(context, strings, rule, style, line),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _rule(
    BuildContext context,
    NamaaStrings strings,
    PasswordRule rule,
    TextStyle style,
    double line,
  ) {
    final colors = NamaaColors.of(context);
    final met = widget.met.contains(rule);
    final missing = widget.missing && !met;
    final fast = NamaaMotion.of(context, NamaaMotion.fastEnter);
    final base = NamaaMotion.of(context, NamaaMotion.baseEnter);
    return Semantics(
      key: ValueKey(rule),
      container: true,
      label: _state(strings, rule),
      child: ExcludeSemantics(
        child: SizedBox(
          height: line,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: NamaaSpace.s1,
            children: [
              SizedBox.square(
                dimension: _mark,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Not yet. It leaves once the circle is nearly there.
                    AnimatedOpacity(
                      opacity: met || missing ? 0 : 1,
                      duration: met ? base : fast,
                      curve: met
                          ? const Interval(0.5, 1, curve: NamaaMotion.easeEnter)
                          : NamaaMotion.easeEnter,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colors.line,
                            width: NamaaLine.border,
                          ),
                        ),
                      ),
                    ),
                    AnimatedScale(
                      scale: met ? 1 : 0,
                      duration: met
                          ? base
                          : NamaaMotion.of(context, NamaaMotion.fastExit),
                      curve: met ? NamaaMotion.easeEnter : NamaaMotion.easeExit,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: colors.text,
                        ),
                        child: Center(
                          child: NamaaIcon(
                            PhosphorIconsLight.check,
                            size: 12,
                            color: colors.bg,
                          ),
                        ),
                      ),
                    ),
                    // Larger than its place, without taking more room.
                    OverflowBox(
                      maxWidth: NamaaIconSize.sm,
                      maxHeight: NamaaIconSize.sm,
                      child: AnimatedOpacity(
                        opacity: missing ? 1 : 0,
                        duration: fast,
                        curve: NamaaMotion.easeEnter,
                        child: NamaaIcon(
                          PhosphorIconsLight.warningCircle,
                          size: NamaaIconSize.sm,
                          color: colors.danger,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: AnimatedDefaultTextStyle(
                  style: style.copyWith(
                    color: missing
                        ? colors.danger
                        : met
                        ? colors.text
                        : colors.text2,
                  ),
                  duration: fast,
                  curve: NamaaMotion.easeEnter,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  child: Text(_word(strings, rule)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
