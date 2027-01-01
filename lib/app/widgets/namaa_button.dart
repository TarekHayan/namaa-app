import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_loader.dart';
import 'package:namaa/app/widgets/namaa_pressable.dart';
import 'package:namaa/app/widgets/namaa_shortcut.dart';
import 'package:namaa/app/widgets/namaa_surface.dart';
import 'package:namaa/app/widgets/namaa_tip.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

enum NamaaButtonKind {
  /// One in a screen.
  primary,
  secondary,
  text,

  /// Deleting only. The trash icon comes with it.
  delete,

  /// The red confirm button of the delete dialog.
  deleteConfirm,
}

/// What a button does while it is busy. Each has its own icon and words.
enum NamaaWork { save, edit, delete, share, other }

enum NamaaButtonStatus { idle, busy, done }

class NamaaButton extends StatefulWidget {
  const NamaaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = NamaaButtonKind.primary,
    this.small = false,
    this.expand = false,
    this.icon,
    this.work,
    this.busyLabel,
    this.doneLabel,
    this.status = NamaaButtonStatus.idle,
    this.shortcut,
    this.haptic = true,
    this.steady = false,
    this.focusNode,
    this.autofocus = false,
    this.style = const NamaaStyle(),
  });

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final NamaaButtonKind kind;
  final bool small;

  /// Takes the whole width.
  final bool expand;

  final Widget? icon;

  /// Set it when the button can be [NamaaButtonStatus.busy]. Room for the busy
  /// and done words is kept from the start, so the width never changes.
  final NamaaWork? work;

  /// The busy words of [NamaaWork.other], such as what is being made.
  final String? busyLabel;

  /// The done words of [NamaaWork.other].
  final String? doneLabel;
  final NamaaButtonStatus status;

  /// Desktop only: runs the button and is written inside it.
  final NamaaShortcut? shortcut;

  /// False when the owner of the button gives the vibration itself.
  final bool haptic;

  /// Only its color answers a press, and it keeps its size.
  final bool steady;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Its color fills the button, whatever its [kind].
  final NamaaStyle style;

  @override
  State<NamaaButton> createState() => _NamaaButtonState();
}

class _NamaaButtonState extends State<NamaaButton> {
  @override
  void didUpdateWidget(NamaaButton old) {
    super.didUpdateWidget(old);
    if (widget.haptic &&
        old.status != NamaaButtonStatus.done &&
        widget.status == NamaaButtonStatus.done) {
      widget.work == NamaaWork.delete
          ? NamaaHaptics.medium(context)
          : NamaaHaptics.success(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final style = widget.style;
    final colors = style.tinted(NamaaColors.of(context));
    final small = widget.small;
    final enabled = widget.onPressed != null;
    final idle = widget.status == NamaaButtonStatus.idle;
    final shortcut = mobile ? null : widget.shortcut;
    final textStyle = style.words(
      mobile
          ? (small ? NamaaText.labelSmall : NamaaText.label)
          : (small ? NamaaText.caption : NamaaText.labelSmall),
    );
    final iconSize =
        style.iconSize ??
        (!mobile && small ? NamaaIconSize.xs : NamaaIconSize.sm);
    final wide =
        mobile &&
        (widget.expand || widget.kind == NamaaButtonKind.primary) &&
        !small;
    return NamaaShortcutListener(
      shortcut: shortcut,
      onInvoke: enabled && idle ? widget.onPressed : null,
      child: NamaaPressable(
        enabled: enabled,
        onTap: idle ? widget.onPressed : null,
        scale: widget.steady
            ? 1
            : wide
            ? NamaaPress.wide
            : NamaaPress.normal,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        corners: style.corners,
        builder: (context, state) {
          final (fill, text) = _colors(widget.kind, colors, state, style);
          final hintColor =
              state.hovered ||
                  state.pressed ||
                  !enabled ||
                  widget.kind != NamaaButtonKind.primary ||
                  style.color != null ||
                  style.textColor != null
              ? text
              : colors.onPrimary2;
          return NamaaSurface(
            color: fill,
            line: enabled ? style.line : colors.line,
            lineWidth: style.lineWidth ?? NamaaLine.border,
            dashed: !enabled,
            corners: style.cornersOr(NamaaRadius.md),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: style.width ?? (widget.expand ? double.infinity : 0),
                minHeight:
                    style.height ??
                    (mobile
                        ? (small ? NamaaMobile.buttonSmall : NamaaMobile.button)
                        : (small
                              ? NamaaDesktop.buttonSmall
                              : NamaaDesktop.button)),
              ),
              child: Padding(
                padding: style.padding ?? _padding(mobile),
                child: IconTheme.merge(
                  data: IconThemeData(color: text, size: iconSize),
                  child: DefaultTextStyle(
                    style: textStyle.copyWith(color: text),
                    textAlign: TextAlign.center,
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: _faces(context, shortcut, hintColor, text),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  EdgeInsets _padding(bool mobile) {
    final isText = widget.kind == NamaaButtonKind.text;
    if (mobile) {
      return widget.small
          ? const EdgeInsets.symmetric(horizontal: 16, vertical: 9)
          : EdgeInsets.symmetric(horizontal: isText ? 16 : 24, vertical: 16);
    }
    return widget.small
        ? const EdgeInsets.symmetric(horizontal: 12, vertical: 5)
        : const EdgeInsets.symmetric(horizontal: 16, vertical: 7);
  }

  Widget _faces(
    BuildContext context,
    NamaaShortcut? shortcut,
    Color hintColor,
    Color color,
  ) {
    final isDelete =
        widget.kind == NamaaButtonKind.delete ||
        widget.kind == NamaaButtonKind.deleteConfirm;
    final idle = _Face(
      icon:
          widget.icon ??
          (isDelete ? const NamaaIcon(PhosphorIconsLight.trash) : null),
      label: widget.label,
      trailing: shortcut == null
          ? null
          : ExcludeSemantics(
              child: Text(
                shortcut.text(context),
                textDirection: TextDirection.ltr,
                style: NamaaText.caption.copyWith(color: hintColor),
              ),
            ),
    );
    final work = widget.work;
    if (work == null) return idle;
    final strings = NamaaStrings.of(context);
    final busy = widget.status == NamaaButtonStatus.busy;
    final done = widget.status == NamaaButtonStatus.done;
    final (icon, busyLabel, doneLabel) = switch (work) {
      NamaaWork.save => (
        NamaaActionIcons.listIn,
        strings.saving,
        strings.saved,
      ),
      NamaaWork.edit => (NamaaActionIcons.pencil, strings.editing, null),
      NamaaWork.delete => (NamaaActionIcons.trash, strings.deleting, null),
      NamaaWork.share => (NamaaActionIcons.share, strings.sharing, null),
      NamaaWork.other => (
        null,
        widget.busyLabel ?? strings.loading,
        widget.doneLabel,
      ),
    };
    return Stack(
      alignment: Alignment.center,
      children: [
        _Layer(
          state: busy || done ? _LayerState.gone : _LayerState.shown,
          child: idle,
        ),
        _Layer(
          state: busy
              ? _LayerState.shown
              : done
              ? _LayerState.gone
              : _LayerState.waiting,
          child: _Face(
            icon: icon == null
                ? (busy
                      ? NamaaLoader(
                          size: IconTheme.of(context).size!,
                          color: color,
                        )
                      : SizedBox.square(dimension: IconTheme.of(context).size))
                : NamaaActionIcon(icon, loop: busy, color: color),
            label: busyLabel,
          ),
        ),
        _Layer(
          state: done ? _LayerState.shown : _LayerState.waiting,
          child: _Face(
            icon: NamaaActionIcon(
              NamaaActionIcons.check,
              play: done,
              color: color,
            ),
            label: doneLabel ?? strings.done,
          ),
        ),
      ],
    );
  }
}

(Color?, Color) _colors(
  NamaaButtonKind kind,
  NamaaColors c,
  NamaaPressState state,
  NamaaStyle style,
) {
  if (!state.enabled) return (null, c.text3);
  if (style.color case final color?) {
    final own = c.withPrimary(color);
    return (
      state.pick(
        normal: color,
        hover: own.primaryHover,
        press: own.primaryPress,
      ),
      style.textColor ?? own.onPrimary,
    );
  }
  final (fill, text) = switch (kind) {
    NamaaButtonKind.primary => (
      state.pick(
        normal: c.primary,
        hover: c.primaryHover,
        press: c.primaryPress,
      ),
      c.onPrimary,
    ),
    NamaaButtonKind.secondary => (
      state.pick(normal: c.fill, hover: c.softHover, press: c.softPress),
      c.text,
    ),
    NamaaButtonKind.text => (
      state.pick(
        normal: c.fill.withValues(alpha: 0),
        hover: c.fill,
        press: c.softHover,
      ),
      c.text,
    ),
    NamaaButtonKind.delete => (
      state.pick(normal: c.fill, hover: c.softHover, press: c.softPress),
      c.danger,
    ),
    NamaaButtonKind.deleteConfirm => (
      state.pick(normal: c.danger, hover: c.dangerHover, press: c.dangerPress),
      c.wordsOn(c.danger),
    ),
  };
  return (fill, style.textColor ?? text);
}

class _Face extends StatelessWidget {
  const _Face({this.icon, required this.label, this.trailing});

  final Widget? icon;
  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: NamaaSpace.s2,
    children: [
      ?icon,
      Flexible(child: Text(label)),
      if (trailing != null)
        Padding(
          padding: const EdgeInsetsDirectional.only(start: NamaaSpace.s1),
          child: trailing,
        ),
    ],
  );
}

enum _LayerState { waiting, shown, gone }

/// One of the faces of a button: waits below, shows, then leaves upward.
class _Layer extends StatelessWidget {
  const _Layer({required this.state, required this.child});

  final _LayerState state;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final shown = state == _LayerState.shown;
    final duration = NamaaMotion.of(
      context,
      shown ? NamaaMotion.baseEnter : NamaaMotion.baseExit,
    );
    final curve = shown ? NamaaMotion.easeEnter : NamaaMotion.easeExit;
    return TweenAnimationBuilder<double>(
      tween: Tween(
        end: switch (state) {
          _LayerState.waiting => NamaaSpace.s2,
          _LayerState.shown => 0,
          _LayerState.gone => -NamaaSpace.s2,
        },
      ),
      duration: duration,
      curve: curve,
      builder: (context, y, child) =>
          Transform.translate(offset: Offset(0, y), child: child),
      child: AnimatedOpacity(
        opacity: shown ? 1 : 0,
        duration: duration,
        curve: curve,
        child: ExcludeSemantics(excluding: !shown, child: child),
      ),
    );
  }
}

/// A round button with an icon only. On desktop its name shows beside it.
class NamaaIconButton extends StatefulWidget {
  const NamaaIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.kind = NamaaButtonKind.secondary,
    this.small = false,
    this.shortcut,
    this.runsShortcut = true,
    this.tipBeside = false,
    this.focusNode,
    this.style = const NamaaStyle(),
  });

  final Widget icon;

  /// Read by screen readers, and shown on desktop.
  final String label;
  final VoidCallback? onPressed;
  final NamaaButtonKind kind;
  final bool small;
  final NamaaShortcut? shortcut;

  /// False when the owner of the button runs [shortcut] itself.
  final bool runsShortcut;
  final bool tipBeside;
  final FocusNode? focusNode;

  /// Its height is the size of the whole button.
  final NamaaStyle style;

  @override
  State<NamaaIconButton> createState() => _NamaaIconButtonState();
}

class _NamaaIconButtonState extends State<NamaaIconButton> {
  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final style = widget.style;
    final colors = style.tinted(NamaaColors.of(context));
    final small = widget.small;
    final shortcut = mobile ? null : widget.shortcut;
    final size =
        style.height ??
        (mobile
            ? (small ? NamaaMobile.buttonSmall : NamaaMobile.button)
            : (small ? NamaaDesktop.buttonSmall : NamaaDesktop.button));
    final iconSize =
        style.iconSize ??
        (mobile
            ? (small ? NamaaIconSize.sm : NamaaIconSize.md)
            : (small ? NamaaIconSize.xs : NamaaIconSize.sm));
    return NamaaShortcutListener(
      shortcut: shortcut,
      onInvoke: widget.runsShortcut ? widget.onPressed : null,
      child: NamaaPressable(
        enabled: widget.onPressed != null,
        onTap: widget.onPressed,
        label: widget.label,
        focusNode: widget.focusNode,
        corners: style.corners,
        builder: (context, state) {
          final (fill, color) = _colors(widget.kind, colors, state, style);
          return NamaaTip(
            text: widget.label,
            shortcut: shortcut?.text(context),
            beside: widget.tipBeside,
            visible: !mobile && (state.hovered || state.ringed),
            child: NamaaSurface(
              color: fill,
              line: state.enabled ? style.line : colors.line,
              lineWidth: style.lineWidth ?? NamaaLine.border,
              dashed: !state.enabled,
              corners: style.cornersOr(NamaaRadius.md),
              child: SizedBox(
                width: style.width ?? size,
                height: size,
                child: IconTheme.merge(
                  data: IconThemeData(color: color, size: iconSize),
                  child: Center(child: widget.icon),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
