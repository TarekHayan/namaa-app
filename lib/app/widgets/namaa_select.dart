import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_picker_box.dart';
import 'package:namaa/app/widgets/namaa_popup.dart';
import 'package:namaa/app/widgets/namaa_pressable.dart';
import 'package:namaa/app/widgets/namaa_sheet.dart';
import 'package:namaa/app/widgets/namaa_surface.dart';
import 'package:namaa/l10n/namaa_strings.dart';

@immutable
class NamaaOption<T> {
  const NamaaOption({
    required this.value,
    required this.label,
    this.icon,
    this.motion,
    this.note,
    this.enabled = true,
  });

  final T value;
  final String label;

  /// A word at the end that says more, such as the day a repeat falls on. Only
  /// where one is chosen.
  final String? note;

  /// A still icon. [motion] is better when the choice has one.
  final IconData? icon;
  final NamaaActionIcons? motion;
  final bool enabled;
}

/// Splits tiles into full rows: three in a row, and two in the last rows when
/// three would leave one alone.
List<int> namaaTileRows(int count) {
  if (count <= 0) return const [];
  if (count == 1) return const [1];
  final pairs = switch (count % 3) {
    1 => 2,
    2 => 1,
    _ => 0,
  };
  return [
    for (var i = 0; i < (count - pairs * 2) ~/ 3; i++) 3,
    for (var i = 0; i < pairs; i++) 2,
  ];
}

/// Chooses one from a list. It closes by itself after the choice.
class NamaaSelect<T> extends StatelessWidget {
  const NamaaSelect({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.placeholder,
    this.help,
    this.error,
    this.icon,
    this.style = const NamaaStyle(),
    this.menuStyle = const NamaaStyle(),
  });

  final String label;
  final List<NamaaOption<T>> options;
  final T? value;

  /// Null disables it.
  final ValueChanged<T>? onChanged;
  final String? placeholder;
  final String? help;
  final String? error;
  final Widget? icon;

  /// The same as in [NamaaPickerBox]. Its accent is also what is chosen in the
  /// menu.
  final NamaaStyle style;

  /// The menu, or the sheet on mobile.
  final NamaaStyle menuStyle;

  @override
  Widget build(BuildContext context) => _SelectBase<T>(
    label: label,
    options: options,
    chosen: {?value},
    onChanged: onChanged == null ? null : (all) => onChanged!(all.last),
    many: false,
    placeholder: placeholder,
    help: help,
    error: error,
    icon: icon,
    style: style,
    menuStyle: menuStyle.openedBy(style),
  );
}

/// Chooses several from a list. It stays open until the user is done.
class NamaaMultiSelect<T> extends StatelessWidget {
  const NamaaMultiSelect({
    super.key,
    required this.label,
    required this.options,
    required this.values,
    required this.onChanged,
    this.placeholder,
    this.help,
    this.error,
    this.icon,
    this.style = const NamaaStyle(),
    this.menuStyle = const NamaaStyle(),
  });

  final String label;
  final List<NamaaOption<T>> options;
  final Set<T> values;
  final ValueChanged<Set<T>>? onChanged;
  final String? placeholder;
  final String? help;
  final String? error;
  final Widget? icon;

  /// Both are the same as in [NamaaSelect].
  final NamaaStyle style;
  final NamaaStyle menuStyle;

  @override
  Widget build(BuildContext context) => _SelectBase<T>(
    label: label,
    options: options,
    chosen: values,
    onChanged: onChanged,
    many: true,
    placeholder: placeholder,
    help: help,
    error: error,
    icon: icon,
    style: style,
    menuStyle: menuStyle.openedBy(style),
  );
}

class _SelectBase<T> extends StatefulWidget {
  const _SelectBase({
    required this.label,
    required this.options,
    required this.chosen,
    required this.onChanged,
    required this.many,
    required this.placeholder,
    required this.help,
    required this.error,
    required this.icon,
    required this.style,
    required this.menuStyle,
  });

  final String label;
  final List<NamaaOption<T>> options;
  final Set<T> chosen;
  final ValueChanged<Set<T>>? onChanged;
  final bool many;
  final String? placeholder;
  final String? help;
  final String? error;
  final Widget? icon;
  final NamaaStyle style;
  final NamaaStyle menuStyle;

  @override
  State<_SelectBase<T>> createState() => _SelectBaseState<T>();
}

class _SelectBaseState<T> extends State<_SelectBase<T>> {
  final FocusNode _focus = FocusNode();
  final List<GlobalKey> _keys = [];
  late final ValueNotifier<Set<T>> _chosen = ValueNotifier({...widget.chosen});
  bool _open = false;
  int _current = -1;
  Timer? _closing;

  @override
  void didUpdateWidget(_SelectBase<T> old) {
    super.didUpdateWidget(old);
    if (!setEquals(_chosen.value, widget.chosen)) {
      final chosen = {...widget.chosen};
      // The sheet listens too, and it is outside this build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _chosen.value = chosen;
      });
    }
  }

  @override
  void dispose() {
    _closing?.cancel();
    _chosen.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool get _enabled => widget.onChanged != null;

  void _setChosen(Set<T> chosen) {
    _chosen.value = chosen;
    widget.onChanged!(chosen);
  }

  void _choose(NamaaOption<T> option, VoidCallback close) {
    if (!option.enabled) return;
    if (widget.many) {
      final chosen = {..._chosen.value};
      if (!chosen.remove(option.value)) chosen.add(option.value);
      _setChosen(chosen);
      return;
    }
    _setChosen({option.value});
    _closing?.cancel();
    // Time to see the icon move. Nothing moves when motion is reduced.
    final wait = NamaaMotion.of(context, NamaaTiming.choiceClose);
    if (wait == Duration.zero) {
      close();
    } else {
      _closing = Timer(wait, close);
    }
  }

  void _toggle() {
    if (NamaaDevice.isMobile(context)) {
      _openSheet();
    } else {
      setState(() {
        _open = !_open;
        _current = widget.options.indexWhere(
          (o) => _chosen.value.contains(o.value),
        );
      });
      if (_open) _focus.requestFocus();
    }
  }

  void _close() {
    _closing?.cancel();
    if (mounted && _open) setState(() => _open = false);
  }

  Future<void> _openSheet() async {
    if (_open) return;
    setState(() => _open = true);
    await showNamaaSheet<void>(
      context,
      title: widget.label,
      builder: (context) {
        final route = ModalRoute.of(context);
        void close() {
          if (route?.isCurrent ?? false) Navigator.of(context).pop();
        }

        return ValueListenableBuilder(
          valueListenable: _chosen,
          builder: (context, chosen, _) => widget.many
              ? _MobileTiles(
                  options: widget.options,
                  chosen: chosen,
                  onTap: (option) => _choose(option, close),
                )
              : Column(
                  spacing: NamaaSpace.s2,
                  children: [
                    for (final option in widget.options)
                      _MobileRow(
                        option: option,
                        chosen: chosen.contains(option.value),
                        onTap: () => _choose(option, close),
                      ),
                  ],
                ),
        );
      },
      footer: widget.many ? _footer : null,
      style: widget.menuStyle,
    );
    _closing?.cancel();
    if (mounted) setState(() => _open = false);
  }

  Widget _footer(BuildContext context) {
    final strings = NamaaStrings.of(context);
    final mobile = NamaaDevice.isMobile(context);
    return ValueListenableBuilder(
      valueListenable: _chosen,
      builder: (context, chosen, _) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        spacing: NamaaSpace.s2,
        children: [
          NamaaButton(
            label: strings.clearAll,
            kind: NamaaButtonKind.text,
            small: !mobile,
            onPressed: chosen.isEmpty ? null : () => _setChosen({}),
          ),
          if (mobile)
            Expanded(
              child: NamaaButton(
                label: strings.done,
                expand: true,
                onPressed: () => Navigator.of(context).pop(),
              ),
            )
          else
            NamaaButton(label: strings.done, small: true, onPressed: _close),
        ],
      ),
    );
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent || NamaaDevice.isMobile(context) || !_enabled) {
      return KeyEventResult.ignored;
    }
    // A button inside the open menu handles its own keys.
    final onBox = _focus.hasPrimaryFocus;
    final key = event.logicalKey;
    if (!_open) {
      if (key != LogicalKeyboardKey.arrowDown || !onBox) {
        return KeyEventResult.ignored;
      }
      _toggle();
      if (_current < 0) _move(1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      _close();
      _focus.requestFocus();
      return KeyEventResult.handled;
    }
    if (!onBox) return KeyEventResult.ignored;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final step = switch (key) {
      LogicalKeyboardKey.arrowDown => 1,
      LogicalKeyboardKey.arrowUp => -1,
      LogicalKeyboardKey.arrowLeft when widget.many => rtl ? 1 : -1,
      LogicalKeyboardKey.arrowRight when widget.many => rtl ? -1 : 1,
      _ => 0,
    };
    if (step != 0) {
      _move(step);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.space || key == LogicalKeyboardKey.enter) {
      if (_current >= 0) _choose(widget.options[_current], _close);
      return KeyEventResult.handled;
    }
    final letter = event.character?.trim().toLowerCase() ?? '';
    if (letter.isEmpty) return KeyEventResult.ignored;
    final count = widget.options.length;
    for (var i = 1; i <= count; i++) {
      final next = (_current + i) % count;
      final option = widget.options[next];
      if (option.enabled && option.label.toLowerCase().startsWith(letter)) {
        _show(next);
        break;
      }
    }
    return KeyEventResult.handled;
  }

  void _move(int step) {
    final count = widget.options.length;
    if (!widget.options.any((o) => o.enabled)) return;
    var next = _current < 0 && step < 0 ? 0 : _current;
    do {
      next = (next + step) % count;
    } while (!widget.options[next].enabled);
    _show(next);
  }

  void _show(int index) {
    setState(() => _current = index);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (index >= _keys.length) return;
      final row = _keys[index].currentContext;
      if (row != null) {
        Scrollable.ensureVisible(
          row,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
        Scrollable.ensureVisible(
          row,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
        );
      }
    });
  }

  /// The first two, and how many are left.
  List<String> _names() {
    final names = [
      for (final option in widget.options)
        if (widget.chosen.contains(option.value)) option.label,
    ];
    return [...names.take(2), if (names.length > 2) '+${names.length - 2}'];
  }

  String? _summary(BuildContext context) {
    final names = _names();
    if (names.isEmpty) return null;
    return names.join(NamaaStrings.of(context).comma);
  }

  @override
  Widget build(BuildContext context) {
    while (_keys.length < widget.options.length) {
      _keys.add(GlobalKey());
    }
    final mobile = NamaaDevice.isMobile(context);
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      onFocusChange: (inside) {
        if (!inside && !NamaaDevice.isMobile(context)) _close();
      },
      child: NamaaPickerBox(
        label: widget.label,
        value: _summary(context),
        pills: widget.many ? _names() : const [],
        placeholder: widget.placeholder,
        icon: widget.icon,
        open: _open,
        onTap: _toggle,
        enabled: _enabled,
        help: widget.help,
        error: widget.error,
        focusNode: _focus,
        style: widget.style,
        wrapBox: mobile
            ? null
            : (box) => NamaaPopup(
                open: _open,
                onClose: _close,
                menu: _desktopMenu,
                style: widget.menuStyle,
                child: box,
              ),
      ),
    );
  }

  Widget _desktopMenu(BuildContext context) => ValueListenableBuilder(
    valueListenable: _chosen,
    builder: (context, chosen, _) {
      if (!widget.many) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 2,
          children: [
            for (final (i, option) in widget.options.indexed)
              NamaaMenuRow(
                key: _keys[i],
                label: option.label,
                icon: option.icon == null && option.motion == null
                    ? null
                    : _OptionIcon(
                        option: option,
                        chosen: chosen.contains(option.value),
                      ),
                chosen: chosen.contains(option.value),
                current: i == _current,
                trailing: option.note == null
                    ? null
                    : _OptionNote(option.note!, style: NamaaText.note),
                onTap: option.enabled ? () => _choose(option, _close) : null,
              ),
          ],
        );
      }
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: NamaaSpace.s2,
        children: [
          Wrap(
            spacing: NamaaSpace.s2,
            runSpacing: NamaaSpace.s2,
            children: [
              for (final (i, option) in widget.options.indexed)
                _DesktopChip(
                  key: _keys[i],
                  option: option,
                  chosen: chosen.contains(option.value),
                  current: i == _current,
                  onTap: () => _choose(option, _close),
                ),
            ],
          ),
          SizedBox(
            height: NamaaLine.border,
            child: ColoredBox(color: NamaaColors.of(context).fill),
          ),
          _footer(context),
        ],
      );
    },
  );
}

class _OptionNote extends StatelessWidget {
  const _OptionNote(this.text, {required this.style, this.color});

  final String text;
  final TextStyle style;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: style.copyWith(color: color ?? NamaaColors.of(context).text2),
  );
}

class _OptionIcon extends StatelessWidget {
  const _OptionIcon({required this.option, required this.chosen});

  final NamaaOption<Object?> option;
  final bool chosen;

  @override
  Widget build(BuildContext context) => option.motion == null
      ? NamaaIcon(option.icon!)
      : NamaaActionIcon(option.motion!, play: chosen, active: chosen);
}

/// A row inside a desktop menu.
class NamaaMenuRow extends StatelessWidget {
  const NamaaMenuRow({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.chosen = false,
    this.current = false,
    this.trailing,
    this.color,
    this.minHeight = NamaaDesktop.row,
    this.canFocus = false,
    this.onHover,
  });

  final String label;

  /// Null disables the row.
  final VoidCallback? onTap;
  final Widget? icon;
  final bool chosen;

  /// The row that the arrow keys reached.
  final bool current;
  final Widget? trailing;
  final Color? color;
  final double minHeight;
  final bool canFocus;
  final VoidCallback? onHover;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    return NamaaPressable(
      enabled: onTap != null,
      onTap: onTap,
      canFocus: canFocus,
      selected: chosen,
      radius: NamaaRadius.row,
      ringGap: -NamaaLine.focus,
      onHover: (over) {
        if (over) onHover?.call();
      },
      builder: (context, state) {
        final text = state.enabled ? color ?? colors.text : colors.text3;
        return CustomPaint(
          foregroundPainter: current && NamaaKeyboardMode.active.value
              ? NamaaRingPainter(
                  color: colors.text,
                  radius: NamaaRadius.row,
                  gap: -NamaaLine.focus,
                )
              : null,
          child: NamaaSurface(
            color: state.pick(
              normal: chosen || current
                  ? colors.fill
                  : colors.fill.withValues(alpha: 0),
              hover: colors.fill,
              press: colors.softHover,
              disabled: colors.fill.withValues(alpha: 0),
            ),
            line: state.enabled ? null : colors.line,
            dashed: !state.enabled,
            corners: BorderRadius.circular(NamaaRadius.row),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minHeight),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: minHeight < NamaaDesktop.row ? 7 : NamaaSpace.s2,
                ),
                child: IconTheme.merge(
                  data: IconThemeData(
                    size: NamaaIconSize.sm,
                    color: color ?? (chosen ? colors.text : colors.text2),
                  ),
                  child: Row(
                    spacing: 12,
                    children: [
                      ?icon,
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                label,
                                style:
                                    (chosen
                                            ? NamaaText.labelSmall
                                            : NamaaText.small)
                                        .copyWith(color: text),
                              ),
                            ),
                            if (trailing != null)
                              Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  start: 12,
                                ),
                                child: trailing,
                              ),
                            NamaaCheckMark(shown: chosen, before: 12),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MobileRow extends StatelessWidget {
  const _MobileRow({
    required this.option,
    required this.chosen,
    required this.onTap,
  });

  final NamaaOption<Object?> option;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    return NamaaPressable(
      enabled: option.enabled,
      onTap: onTap,
      selected: chosen,
      scale: NamaaPress.wide,
      builder: (context, state) {
        final text = !state.enabled
            ? colors.text3
            : chosen
            ? colors.onPrimary
            : colors.text;
        return NamaaSurface(
          color: chosen
              ? state.pick(normal: colors.primary, press: colors.primaryPress)
              : state.pick(
                  normal: colors.fill,
                  press: colors.softPress,
                  disabled: colors.fill.withValues(alpha: 0),
                ),
          line: state.enabled ? null : colors.line,
          dashed: !state.enabled,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: NamaaMobile.button),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: IconTheme.merge(
                data: IconThemeData(color: text, size: NamaaIconSize.md),
                child: Row(
                  spacing: 12,
                  children: [
                    if (option.icon != null || option.motion != null)
                      _OptionIcon(option: option, chosen: chosen),
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              option.label,
                              style: NamaaText.body.copyWith(color: text),
                            ),
                          ),
                          if (option.note != null)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(
                                start: 12,
                              ),
                              child: _OptionNote(
                                option.note!,
                                style: NamaaText.small,
                                color: chosen || !state.enabled ? text : null,
                              ),
                            ),
                          NamaaCheckMark(shown: chosen, before: 12),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MobileTiles<T> extends StatelessWidget {
  const _MobileTiles({
    required this.options,
    required this.chosen,
    required this.onTap,
  });

  final List<NamaaOption<T>> options;
  final Set<T> chosen;
  final ValueChanged<NamaaOption<T>> onTap;

  @override
  Widget build(BuildContext context) {
    // Large text has no room in a tile, so each choice takes a whole row.
    final wide = MediaQuery.textScalerOf(context).scale(1) > 1.5;
    var start = 0;
    return Column(
      spacing: NamaaSpace.s2,
      children: [
        for (final count
            in wide
                ? List.filled(options.length, 1)
                : namaaTileRows(options.length))
          IntrinsicHeight(
            child: Row(
              spacing: NamaaSpace.s2,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final option in options.sublist(start, start += count))
                  Expanded(
                    child: _MobileTile(
                      option: option,
                      chosen: chosen.contains(option.value),
                      flat: wide,
                      onTap: () => onTap(option),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _MobileTile extends StatelessWidget {
  const _MobileTile({
    required this.option,
    required this.chosen,
    required this.flat,
    required this.onTap,
  });

  final NamaaOption<Object?> option;
  final bool chosen;
  final bool flat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    return NamaaPressable(
      enabled: option.enabled,
      onTap: onTap,
      button: false,
      checked: chosen,
      scale: NamaaPress.wide,
      builder: (context, state) {
        final text = !state.enabled
            ? colors.text3
            : chosen
            ? colors.onPrimary
            : colors.text;
        final icon = option.icon == null && option.motion == null
            ? null
            : _OptionIcon(option: option, chosen: chosen);
        final label = Text(
          option.label,
          textAlign: flat ? TextAlign.start : TextAlign.center,
          style: NamaaText.body.copyWith(color: text),
        );
        return NamaaSurface(
          color: chosen
              ? state.pick(normal: colors.primary, press: colors.primaryPress)
              : state.pick(
                  normal: colors.fill,
                  press: colors.softPress,
                  disabled: colors.fill.withValues(alpha: 0),
                ),
          line: state.enabled ? null : colors.line,
          dashed: !state.enabled,
          child: IconTheme.merge(
            data: IconThemeData(color: text, size: NamaaIconSize.tile),
            child: flat
                ? ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: NamaaMobile.listRow,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      child: Row(
                        spacing: 12,
                        children: [
                          ?icon,
                          Expanded(
                            child: Row(
                              children: [
                                Expanded(child: label),
                                NamaaCheckMark(
                                  shown: chosen,
                                  before: 12,
                                  size: NamaaIconSize.sm,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : Stack(
                    children: [
                      Container(
                        constraints: const BoxConstraints(
                          minHeight: NamaaMobile.tile,
                        ),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 12,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          spacing: NamaaSpace.s1,
                          children: [?icon, label],
                        ),
                      ),
                      PositionedDirectional(
                        top: 10,
                        end: 12,
                        child: NamaaCheckMark(
                          shown: chosen,
                          size: NamaaIconSize.sm,
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}

class _DesktopChip extends StatefulWidget {
  const _DesktopChip({
    super.key,
    required this.option,
    required this.chosen,
    required this.current,
    required this.onTap,
  });

  final NamaaOption<Object?> option;
  final bool chosen;
  final bool current;
  final VoidCallback onTap;

  @override
  State<_DesktopChip> createState() => _DesktopChipState();
}

class _DesktopChipState extends State<_DesktopChip> {
  late bool _ticked = widget.chosen;
  Timer? _timer;

  /// Without an icon to turn from, the check mark is drawn.
  bool _draws = false;

  bool get _hasIcon =>
      widget.option.icon != null || widget.option.motion != null;

  @override
  void didUpdateWidget(_DesktopChip old) {
    super.didUpdateWidget(old);
    if (old.chosen == widget.chosen) return;
    _timer?.cancel();
    if (!widget.chosen || widget.option.motion == null) {
      _ticked = widget.chosen;
      _draws = widget.chosen;
      return;
    }
    // The icon moves first, then it turns into the check mark.
    final wait = NamaaMotion.of(context, NamaaTiming.choiceCheck);
    if (wait == Duration.zero) {
      _ticked = true;
    } else {
      _timer = Timer(wait, () {
        if (mounted) setState(() => _ticked = true);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    return NamaaPressable(
      enabled: widget.option.enabled,
      onTap: widget.onTap,
      canFocus: false,
      button: false,
      checked: widget.chosen,
      builder: (context, state) {
        final text = !state.enabled
            ? colors.text3
            : widget.chosen
            ? colors.onPrimary
            : colors.text;
        return CustomPaint(
          foregroundPainter: widget.current && NamaaKeyboardMode.active.value
              ? NamaaRingPainter(color: colors.text, radius: NamaaRadius.md)
              : null,
          child: NamaaSurface(
            color: widget.chosen
                ? state.pick(
                    normal: colors.primary,
                    hover: colors.primaryHover,
                    press: colors.primaryPress,
                  )
                : state.pick(
                    normal: colors.fill.withValues(alpha: 0),
                    hover: colors.fill,
                    press: colors.softHover,
                  ),
            line: !state.enabled
                ? colors.line
                : widget.chosen
                ? colors.primaryEdge
                : state.hovered || state.pressed
                ? colors.text
                : colors.line,
            dashed: !state.enabled,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: NamaaDesktop.chip),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: NamaaSpace.s2,
                ),
                child: IconTheme.merge(
                  data: IconThemeData(color: text, size: NamaaIconSize.sm),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: NamaaSpace.s2,
                    children: [
                      if (_hasIcon || widget.chosen)
                        SizedBox.square(
                          dimension: NamaaIconSize.sm,
                          child: AnimatedSwitcher(
                            duration: NamaaMotion.of(
                              context,
                              NamaaMotion.fastEnter,
                            ),
                            child: _ticked || !_hasIcon
                                ? NamaaActionIcon(
                                    NamaaActionIcons.check,
                                    playOnShow: _draws,
                                  )
                                : _OptionIcon(
                                    option: widget.option,
                                    chosen: widget.chosen,
                                  ),
                          ),
                        ),
                      Flexible(
                        child: Text(
                          widget.option.label,
                          style: NamaaText.small.copyWith(color: text),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
