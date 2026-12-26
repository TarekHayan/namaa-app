import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_field.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
import 'package:namaa/app/widgets/namaa_loader.dart';
import 'package:namaa/app/widgets/namaa_pressable.dart';
import 'package:namaa/app/widgets/namaa_surface.dart';

enum NamaaToggleKind {
  /// Turns something on or off at once.
  toggle,

  /// Agrees to something, or picks several choices.
  check,

  /// Picks one choice.
  radio,
}

/// A switch, a check box or a radio circle with its words. The whole row can
/// be pressed.
class NamaaToggle extends StatefulWidget {
  const NamaaToggle({
    super.key,
    this.kind = NamaaToggleKind.toggle,
    required this.label,
    this.description,
    this.icon,
    required this.value,
    required this.onChanged,
    this.busy = false,
    this.error,
    this.focusNode,
    this.style = const NamaaStyle(),
  });

  final NamaaToggleKind kind;
  final String label;
  final String? description;
  final Widget? icon;
  final bool value;

  /// Null disables it.
  final ValueChanged<bool>? onChanged;
  final bool busy;

  /// Says what went wrong. For a switch that failed, put [value] back too.
  final String? error;
  final FocusNode? focusNode;

  /// Its text and padding are for the words. The rest is for the mark: see
  /// [NamaaToggleMark.style].
  final NamaaStyle style;

  @override
  State<NamaaToggle> createState() => _NamaaToggleState();
}

class _NamaaToggleState extends State<NamaaToggle> {
  @override
  void didUpdateWidget(NamaaToggle old) {
    super.didUpdateWidget(old);
    if (widget.kind == NamaaToggleKind.toggle &&
        old.error == null &&
        widget.error != null) {
      NamaaHaptics.error(context);
    }
  }

  void _tap() {
    if (widget.kind == NamaaToggleKind.toggle) NamaaHaptics.light(context);
    if (widget.kind == NamaaToggleKind.radio && widget.value) return;
    widget.onChanged!(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final style = widget.style;
    final colors = style.tinted(NamaaColors.of(context));
    final enabled = widget.onChanged != null;
    final isSwitch = widget.kind == NamaaToggleKind.toggle;
    final inGroup = _InGroup.of(context);
    final row = NamaaPressable(
      enabled: enabled,
      onTap: widget.busy ? null : _tap,
      focusNode: widget.focusNode,
      scale: 1,
      button: false,
      toggled: isSwitch ? widget.value : null,
      checked: isSwitch ? null : widget.value,
      exclusive: widget.kind == NamaaToggleKind.radio ? true : null,
      showRing: false,
      builder: (context, state) {
        final mark = CustomPaint(
          foregroundPainter: state.ringed
              ? NamaaRingPainter(
                  color: colors.text,
                  radius: widget.kind != NamaaToggleKind.check
                      ? NamaaRadius.md
                      : mobile
                      ? NamaaRadius.mobileCheck
                      : NamaaRadius.desktopCheck,
                  corners: style.corners?.resolve(Directionality.of(context)),
                )
              : null,
          child: NamaaToggleMark(
            kind: widget.kind,
            value: widget.value,
            busy: widget.busy,
            error: widget.error != null,
            state: state,
            style: style,
          ),
        );
        final words = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.label,
              style: style
                  .words(mobile ? NamaaText.body : NamaaText.small)
                  .copyWith(color: enabled ? colors.text : colors.text3),
            ),
            if (widget.description != null)
              Text(
                widget.description!,
                style: (mobile ? NamaaText.small : NamaaText.note).copyWith(
                  color: enabled ? colors.text2 : colors.text3,
                ),
              ),
          ],
        );
        final icon = widget.icon == null
            ? null
            : IconTheme.merge(
                data: IconThemeData(
                  color: enabled ? colors.text2 : colors.text3,
                  size:
                      style.iconSize ??
                      (mobile ? NamaaIconSize.md : NamaaDesktop.toggleIcon),
                ),
                child: widget.icon!,
              );
        if (mobile) {
          return ColoredBox(
            color: colors.fill.withValues(
              alpha: state.pressed ? colors.fill.a : 0,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: NamaaMobile.button),
              child: Padding(
                padding:
                    style.padding ??
                    const EdgeInsets.symmetric(
                      horizontal: NamaaSpace.s4,
                      vertical: NamaaSpace.s2,
                    ),
                child: Row(
                  spacing: NamaaSpace.s3,
                  children: [
                    ?icon,
                    Expanded(child: words),
                    mark,
                  ],
                ),
              ),
            ),
          );
        }
        return ConstrainedBox(
          constraints: const BoxConstraints(minHeight: NamaaDesktop.toggleRow),
          child: Padding(
            padding:
                style.padding ??
                const EdgeInsets.symmetric(vertical: NamaaSpace.s1),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: NamaaSpace.s2,
              children: [
                mark,
                Flexible(child: words),
                ?icon,
              ],
            ),
          ),
        );
      },
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: mobile
          ? CrossAxisAlignment.stretch
          : CrossAxisAlignment.start,
      children: [
        if (mobile && !inGroup)
          ClipRRect(
            borderRadius: BorderRadius.circular(NamaaRadius.md),
            child: row,
          )
        else
          row,
        if (widget.error != null)
          Padding(
            padding: mobile
                ? const EdgeInsets.fromLTRB(
                    NamaaSpace.s4,
                    0,
                    NamaaSpace.s4,
                    NamaaSpace.s2,
                  )
                : EdgeInsets.zero,
            child: NamaaErrorText(widget.error!),
          ),
      ],
    );
  }
}

class _InGroup extends InheritedWidget {
  const _InGroup({required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_InGroup>() != null;

  @override
  bool updateShouldNotify(_InGroup old) => false;
}

/// Toggles that belong together: one card on mobile, side by side on desktop.
class NamaaToggleGroup extends StatelessWidget {
  const NamaaToggleGroup({
    super.key,
    required this.children,
    this.error,
    this.style = const NamaaStyle(),
  });

  final List<Widget> children;

  /// A problem with the whole group.
  final String? error;

  /// The card around them. On desktop it is there only if this gives it a color
  /// or an edge. Its accent goes to every toggle in it.
  final NamaaStyle style;

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final colors = style.holding(NamaaColors.of(context));
    if (!mobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          NamaaSurface(
            color: style.color,
            line: style.line,
            lineWidth: style.lineWidth ?? NamaaLine.border,
            corners: style.cornersOr(NamaaRadius.md),
            child: Padding(
              padding: style.padding ?? EdgeInsets.zero,
              child: NamaaColorScope.part(
                context,
                colors: colors,
                child: Wrap(spacing: NamaaSpace.s4, children: children),
              ),
            ),
          ),
          if (error != null) NamaaErrorText(error!),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        NamaaSurface(
          color: style.color ?? colors.card,
          line: error == null ? style.line ?? colors.border : colors.danger,
          lineWidth: error == null
              ? style.lineWidth ?? NamaaLine.border
              : NamaaLine.active,
          corners: style.cornersOr(NamaaRadius.md),
          child: ClipRRect(
            borderRadius: style.cornersOr(NamaaRadius.md),
            child: _InGroup(
              child: Padding(
                padding: style.padding ?? EdgeInsets.zero,
                child: NamaaColorScope.part(
                  context,
                  colors: colors,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final (i, child) in children.indexed) ...[
                        if (i > 0)
                          SizedBox(
                            height: NamaaLine.border,
                            width: double.infinity,
                            child: ColoredBox(color: colors.border),
                          ),
                        child,
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (error != null) NamaaFieldNote(error: error),
      ],
    );
  }
}

@immutable
class NamaaRadioOption<T> {
  const NamaaRadioOption({
    required this.value,
    required this.label,
    this.description,
    this.icon,
    this.enabled = true,
  });

  final T value;
  final String label;
  final String? description;
  final Widget? icon;
  final bool enabled;
}

/// Radio circles where one is chosen. The arrow keys move between them.
class NamaaRadioGroup<T> extends StatefulWidget {
  const NamaaRadioGroup({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.error,
    this.style = const NamaaStyle(),
    this.groupStyle = const NamaaStyle(),
  });

  final List<NamaaRadioOption<T>> options;
  final T? value;
  final ValueChanged<T>? onChanged;
  final String? error;

  /// Every circle and its words, as in [NamaaToggle].
  final NamaaStyle style;

  /// What is around them, as in [NamaaToggleGroup].
  final NamaaStyle groupStyle;

  @override
  State<NamaaRadioGroup<T>> createState() => _NamaaRadioGroupState<T>();
}

class _NamaaRadioGroupState<T> extends State<NamaaRadioGroup<T>> {
  final List<FocusNode> _nodes = [];

  void _syncNodes() {
    while (_nodes.length < widget.options.length) {
      _nodes.add(FocusNode());
    }
    while (_nodes.length > widget.options.length) {
      _nodes.removeLast().dispose();
    }
    // Tab enters the group once, at the chosen circle.
    final chosen = widget.options.indexWhere((o) => o.value == widget.value);
    final entry = chosen >= 0
        ? chosen
        : widget.options.indexWhere((o) => o.enabled);
    for (final (i, node) in _nodes.indexed) {
      node.skipTraversal = i != entry;
    }
  }

  @override
  void dispose() {
    for (final node in _nodes) {
      node.dispose();
    }
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent || widget.onChanged == null) {
      return KeyEventResult.ignored;
    }
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowDown => 1,
      LogicalKeyboardKey.arrowUp => -1,
      LogicalKeyboardKey.arrowLeft => rtl ? 1 : -1,
      LogicalKeyboardKey.arrowRight => rtl ? -1 : 1,
      _ => 0,
    };
    final from = _nodes.indexWhere((node) => node.hasFocus);
    if (step == 0 || from < 0) return KeyEventResult.ignored;
    final count = widget.options.length;
    for (var i = 1; i <= count; i++) {
      final next = (from + step * i) % count;
      if (!widget.options[next].enabled) continue;
      _nodes[next].requestFocus();
      if (widget.options[next].value != widget.value) {
        widget.onChanged!(widget.options[next].value);
      }
      break;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    _syncNodes();
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: NamaaToggleGroup(
        error: widget.error,
        style: widget.groupStyle,
        children: [
          for (final (i, option) in widget.options.indexed)
            NamaaToggle(
              kind: NamaaToggleKind.radio,
              label: option.label,
              description: option.description,
              icon: option.icon,
              value: option.value == widget.value,
              focusNode: _nodes[i],
              style: widget.style,
              onChanged: option.enabled && widget.onChanged != null
                  ? (_) => widget.onChanged!(option.value)
                  : null,
            ),
        ],
      ),
    );
  }
}

/// The mark alone: a switch, a box or a circle, inside something that can be
/// pressed.
class NamaaToggleMark extends StatelessWidget {
  const NamaaToggleMark({
    super.key,
    required this.kind,
    required this.value,
    this.busy = false,
    this.error = false,
    required this.state,
    this.style = const NamaaStyle(),
  });

  final NamaaToggleKind kind;
  final bool value;
  final bool busy;
  final bool error;
  final NamaaPressState state;

  /// Its accent is the color when it is on, its color and line when it is off,
  /// and its height is its size.
  final NamaaStyle style;

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final colors = style.tinted(NamaaColors.of(context));
    final enabled = state.enabled;
    final strong = enabled && (error || state.hovered);
    final edge = !enabled
        ? colors.line
        : error
        ? colors.danger
        : value
        ? colors.primaryEdge
        : state.hovered || state.pressed
        ? colors.text
        : style.line ?? colors.line;
    final edgeWidth = style.lineWidth ?? NamaaLine.border;
    if (kind == NamaaToggleKind.toggle) {
      return _switch(
        context,
        mobile,
        colors,
        edge,
        strong ? NamaaLine.active : edgeWidth,
      );
    }
    final approved = mobile ? NamaaMobile.check : NamaaDesktop.check;
    final size = style.height ?? approved;
    final scale = size / approved;
    if (busy) return NamaaLoader(size: size);
    final radio = kind == NamaaToggleKind.radio;
    final filled = value && !radio;
    return AnimatedScale(
      scale: state.pressed && !MediaQuery.disableAnimationsOf(context)
          ? NamaaPress.small
          : 1,
      duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
      curve: NamaaMotion.easeEnter,
      child: NamaaSurface(
        color: !enabled
            ? null
            : filled
            ? colors.primary
            : state.pressed
            ? colors.softPress
            : style.color ?? colors.card,
        line: edge,
        lineWidth: strong || (radio && value && enabled)
            ? NamaaLine.active
            : edgeWidth,
        dashed: !enabled,
        corners: style.cornersOr(
          radio
              ? size
              : mobile
              ? NamaaRadius.mobileCheck
              : NamaaRadius.desktopCheck,
        ),
        child: SizedBox.square(
          dimension: size,
          child: Center(
            child: radio
                ? _dot(
                    context,
                    !enabled
                        ? colors.text3
                        : style.color == null
                        ? colors.primaryEdge
                        : colors.over(style.color!).primary,
                    (mobile ? NamaaMobile.radioDot : NamaaDesktop.radioDot) *
                        scale,
                  )
                : NamaaCheckMark(
                    shown: value,
                    bold: true,
                    size: (mobile ? NamaaIconSize.xs : 12) * scale,
                    color: enabled ? colors.onPrimary : colors.text3,
                  ),
          ),
        ),
      ),
    );
  }

  Widget _dot(BuildContext context, Color color, double size) => AnimatedScale(
    scale: value ? 1 : 0,
    duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
    curve: NamaaMotion.easeEnter,
    child: SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
    ),
  );

  Widget _switch(
    BuildContext context,
    bool mobile,
    NamaaColors colors,
    Color edge,
    double edgeWidth,
  ) {
    final approved = mobile
        ? NamaaMobile.switchHeight
        : NamaaDesktop.switchHeight;
    final height = style.height ?? approved;
    final scale = height / approved;
    final width =
        style.width ??
        (mobile ? NamaaMobile.switchWidth : NamaaDesktop.switchWidth) * scale;
    final thumb =
        (mobile ? NamaaMobile.switchThumb : NamaaDesktop.switchThumb) * scale;
    final pressed =
        (mobile
            ? NamaaMobile.switchThumbPressed
            : NamaaDesktop.switchThumbPressed) *
        scale;
    final gap = NamaaSpace.s1 * scale;
    final enabled = state.enabled;
    final off = style.color == null ? colors : colors.over(style.color!);
    return NamaaSurface(
      color: !enabled
          ? null
          : value
          ? colors.primary
          : style.color ?? colors.fill,
      line: edge,
      lineWidth: edgeWidth,
      dashed: !enabled,
      corners: style.cornersOr(NamaaRadius.md),
      fadesWithTheme: true,
      child: SizedBox(
        width: width,
        height: height,
        child: Padding(
          padding: EdgeInsets.all(gap),
          child: AnimatedAlign(
            alignment: value
                ? AlignmentDirectional.centerEnd
                : AlignmentDirectional.centerStart,
            duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
            curve: NamaaMotion.easeEnter,
            child: AnimatedContainer(
              duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
              curve: NamaaMotion.easeEnter,
              width: state.pressed ? pressed : thumb,
              height: thumb,
              decoration: BoxDecoration(
                color: !enabled
                    ? null
                    : value
                    ? colors.onPrimary
                    : off.line,
                border: enabled ? null : Border.all(color: colors.text3),
                borderRadius: style.innerCorners(
                  thumb,
                  gap,
                  Directionality.of(context),
                ),
              ),
              child: busy
                  ? Center(
                      child: NamaaLoader(
                        size: thumb - 2,
                        color: value ? colors.primary : off.bg,
                      ),
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
