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
import 'package:namaa/app/widgets/namaa_card.dart';
import 'package:namaa/app/widgets/namaa_glass.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
import 'package:namaa/app/widgets/namaa_scroll.dart';
import 'package:namaa/app/widgets/namaa_sheet.dart';
import 'package:namaa/l10n/namaa_strings.dart';

/// What a dialog shows while its owner changes it.
@immutable
class NamaaDialogNow {
  const NamaaDialogNow({
    required this.description,
    this.room,
    this.busy = false,
    this.locked = false,
    this.done = false,
    this.dropped = false,
  });

  /// In place of the description. It is told to a screen reader as it changes.
  final Widget description;

  /// The least height of the description, so the dialog does not shake.
  final double? room;

  /// The confirm button shows that it works. The cancel button still works.
  final bool busy;

  /// Nothing can be pressed, and the dialog cannot be left.
  final bool locked;

  /// It closes, with the good answer.
  final bool done;

  /// It closes without an answer, also when locked: what it asked about is
  /// gone.
  final bool dropped;
}

/// Stops the user before something that matters. Gives true when they
/// confirmed and the action worked.
///
/// [title] is a question, [description] says what will happen, and the buttons
/// are actions: never "OK" and "Cancel".
Future<bool> showNamaaDialog(
  BuildContext context, {
  required String title,
  String? description,
  Widget? icon,
  required String confirmLabel,
  required String cancelLabel,

  /// Shows its progress in the confirm button. Give back null when it worked,
  /// or the words of the problem to stay open and show them.
  Future<String?> Function()? onConfirm,
  NamaaWork work = NamaaWork.save,

  /// The red confirm button. The keyboard starts on the cancel button.
  bool deletes = false,

  /// Its accent is the confirm button, its width is the most it takes, and its
  /// text is the title.
  NamaaStyle style = const NamaaStyle(),

  /// Above the words on the phone and at their end on the computer, in place
  /// of the icon.
  Widget? picture,

  /// Makes the owner the one who changes the dialog: the confirm button calls
  /// [onPress] and the dialog stays until it is done.
  ValueListenable<NamaaDialogNow>? now,
  VoidCallback? onPress,

  /// The words of the confirm button while it is busy.
  String? busyLabel,

  /// The mouse came over the confirm button, or left it.
  ValueChanged<bool>? onConfirmHover,
  Key? messageKey,
  Key? descriptionKey,
  Key? confirmKey,
  Key? cancelKey,
}) async {
  assert(now == null || onPress != null);
  final navigator = Navigator.of(context, rootNavigator: true);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  final route = _DialogRoute(
    themes: themes,
    tint: NamaaTint.carry(context),
    scrim: NamaaColors.of(context).scrim,
    closeLabel: NamaaStrings.of(context).close,
    still: MediaQuery.disableAnimationsOf(context),
    child: _Dialog(
      title: title,
      description: description,
      icon: icon,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      onConfirm: onConfirm,
      work: deletes ? NamaaWork.delete : work,
      deletes: deletes,
      style: style,
      picture: picture,
      now: now,
      onPress: onPress,
      busyLabel: busyLabel,
      onConfirmHover: onConfirmHover,
      messageKey: messageKey,
      descriptionKey: descriptionKey,
      confirmKey: confirmKey,
      cancelKey: cancelKey,
    ),
  );
  if (NamaaDevice.isMobile(context) && !await namaaHideKeyboard(context)) {
    return false;
  }
  if (!navigator.mounted) return false;
  return await navigator.push(route) ?? false;
}

class _DialogRoute extends PopupRoute<bool> {
  _DialogRoute({
    required this.themes,
    required this.tint,
    required this.scrim,
    required this.closeLabel,
    required this.still,
    required this.child,
  });

  final CapturedThemes themes;
  final Widget Function(Widget child) tint;
  final Color scrim;
  final String closeLabel;
  final bool still;
  final Widget child;

  @override
  Color get barrierColor => scrim;

  @override
  bool get barrierDismissible => true;

  @override
  String get barrierLabel => closeLabel;

  @override
  Duration get transitionDuration =>
      still ? Duration.zero : NamaaMotion.baseEnter;

  @override
  Duration get reverseTransitionDuration =>
      still ? Duration.zero : NamaaMotion.baseExit;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => themes.wrap(tint(child));
}

class _Dialog extends StatefulWidget {
  const _Dialog({
    required this.title,
    required this.description,
    required this.icon,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.onConfirm,
    required this.work,
    required this.deletes,
    required this.style,
    required this.picture,
    required this.now,
    required this.onPress,
    required this.busyLabel,
    required this.onConfirmHover,
    required this.messageKey,
    required this.descriptionKey,
    required this.confirmKey,
    required this.cancelKey,
  });

  final Widget? picture;
  final ValueListenable<NamaaDialogNow>? now;
  final VoidCallback? onPress;
  final String? busyLabel;
  final ValueChanged<bool>? onConfirmHover;
  final Key? messageKey;
  final Key? descriptionKey;
  final Key? confirmKey;
  final Key? cancelKey;

  final String title;
  final String? description;
  final Widget? icon;
  final String confirmLabel;
  final String cancelLabel;
  final Future<String?> Function()? onConfirm;
  final NamaaWork work;
  final bool deletes;
  final NamaaStyle style;

  @override
  State<_Dialog> createState() => _DialogState();
}

class _DialogState extends State<_Dialog> with SingleTickerProviderStateMixin {
  final FocusNode _confirm = FocusNode();
  final FocusNode _cancel = FocusNode();
  late final AnimationController _drag = AnimationController.unbounded(
    vsync: this,
  );
  CurvedAnimation? _show;
  NamaaButtonStatus _status = NamaaButtonStatus.idle;
  String? _problem;
  bool _passed = false;

  bool get _idle => _status == NamaaButtonStatus.idle;

  /// Cannot be left now.
  bool get _locked => widget.now?.value.locked ?? !_idle;

  bool _wasBusy = false;

  @override
  void initState() {
    super.initState();
    widget.now?.addListener(_changed);
    // It may have been dropped before it was shown.
    if (widget.now?.value.dropped ?? false) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _changed();
      });
    }
  }

  void _changed() {
    final now = widget.now!.value;
    if (now.dropped) {
      final route = ModalRoute.of(context);
      if (route == null || !route.isActive) return;
      final navigator = Navigator.of(context);
      route.isCurrent ? navigator.pop(false) : navigator.removeRoute(route);
      return;
    }
    if (now.done) {
      // Only itself, whatever else is on top.
      final route = ModalRoute.of(context);
      if (route != null && route.isCurrent) Navigator.of(context).pop(true);
      return;
    }
    // The work gave up: the keyboard is on the button again.
    if (_wasBusy && !now.busy) _confirm.requestFocus();
    _wasBusy = now.busy;
    setState(() {
      _status = now.busy ? NamaaButtonStatus.busy : NamaaButtonStatus.idle;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _show ??= CurvedAnimation(
      parent: ModalRoute.of(context)!.animation!,
      curve: NamaaMotion.easeEnter,
      reverseCurve: NamaaMotion.easeExit.flipped,
    );
  }

  @override
  void dispose() {
    widget.now?.removeListener(_changed);
    _show?.dispose();
    _drag.dispose();
    _confirm.dispose();
    _cancel.dispose();
    super.dispose();
  }

  void _close() => Navigator.of(context).pop(false);

  Future<void> _run() async {
    if (!_idle) return;
    if (widget.now != null) return widget.onPress!();
    final still = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _status = NamaaButtonStatus.busy;
      _problem = null;
    });
    // The lid of the trash shuts before the dialog leaves.
    final lid = widget.deletes && !still
        ? Future<void>.delayed(NamaaTiming.trashShut)
        : null;
    final String? problem;
    try {
      problem = await widget.onConfirm?.call();
    } catch (_) {
      // Still reported as an error, but the user is not locked in here.
      if (mounted) setState(() => _status = NamaaButtonStatus.idle);
      rethrow;
    }
    if (problem == null) await lid;
    if (!mounted) return;
    if (problem != null) {
      NamaaHaptics.error(context);
      setState(() {
        _status = NamaaButtonStatus.idle;
        _problem = problem;
      });
      return;
    }
    if (widget.deletes) {
      NamaaHaptics.medium(context);
    } else if (widget.onConfirm != null) {
      setState(() => _status = NamaaButtonStatus.done);
      await Future<void>.delayed(NamaaTiming.dialogDone);
      if (!mounted) return;
    }
    Navigator.of(context).pop(true);
  }

  void _pull(double delta) {
    _drag.value = (_drag.value + delta).clamp(0.0, double.infinity);
    final passed = _drag.value > NamaaMobile.dragToClose;
    if (passed != _passed) {
      _passed = passed;
      NamaaHaptics.tick(context);
    }
  }

  void _drop(DragEndDetails _) {
    if (_drag.value > NamaaMobile.dragToClose) {
      _close();
      return;
    }
    _passed = false;
    _drag.animateTo(
      0,
      duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
      curve: NamaaMotion.easeEnter,
    );
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.tab) {
      (_confirm.hasFocus ? _cancel : _confirm).requestFocus();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final media = MediaQuery.of(context);
    final bar = namaaSystemBar(context);
    final show = _show!;
    Widget glass = NamaaGlass(
      radius: NamaaRadius.lg,
      style: widget.style,
      reveal: show,
      child: Material(
        type: MaterialType.transparency,
        child: Builder(builder: mobile ? _mobile : _desktop),
      ),
    );
    if (mobile) {
      glass = GestureDetector(
        excludeFromSemantics: true,
        onVerticalDragUpdate: _locked ? null : (d) => _pull(d.delta.dy),
        onVerticalDragEnd: _locked ? null : _drop,
        child: glass,
      );
    }
    return PopScope(
      // When the work is done it leaves by itself, with the good answer.
      canPop: !_locked,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: _onKey,
        child: Padding(
          padding: mobile
              ? EdgeInsets.fromLTRB(
                  NamaaMobile.sheetGap,
                  media.viewPadding.top + NamaaMobile.sheetGap,
                  NamaaMobile.sheetGap,
                  bar > 0 ? bar + NamaaMobile.sheetGap : NamaaMobile.dockBottom,
                )
              : const EdgeInsets.all(NamaaSpace.s3),
          child: Align(
            alignment: mobile ? Alignment.bottomCenter : Alignment.center,
            child: AnimatedBuilder(
              animation: Listenable.merge([show, _drag]),
              builder: (context, child) => Transform.translate(
                offset: Offset(
                  0,
                  _drag.value + (1 - show.value) * NamaaMobile.sheetRise,
                ),
                child: child,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth:
                      widget.style.width ??
                      (mobile
                          ? NamaaMobile.sheetMaxWidth
                          : NamaaDesktop.dialog),
                ),
                child: Semantics(
                  scopesRoute: true,
                  namesRoute: true,
                  explicitChildNodes: true,
                  label: widget.title,
                  child: KeyedSubtree(key: widget.messageKey, child: glass),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _circle(BuildContext context, double size, double iconSize) {
    final colors = NamaaColors.of(context);
    final color = widget.deletes ? colors.danger : colors.text;
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(shape: BoxShape.circle, color: colors.fill),
        child: IconTheme.merge(
          data: IconThemeData(
            size: widget.style.iconSize ?? iconSize,
            color: color,
          ),
          child: Center(
            child:
                widget.icon ??
                NamaaActionIcon(
                  NamaaActionIcons.trash,
                  play: _status == NamaaButtonStatus.busy,
                ),
          ),
        ),
      ),
    );
  }

  bool get _hasIcon =>
      widget.picture == null && (widget.icon != null || widget.deletes);

  Widget _yes({required bool expand}) {
    final button = NamaaButton(
      key: widget.confirmKey,
      label: widget.confirmLabel,
      kind: widget.deletes
          ? NamaaButtonKind.deleteConfirm
          : NamaaButtonKind.primary,
      expand: expand,
      work: widget.busyLabel != null
          ? NamaaWork.other
          : widget.onConfirm == null && !widget.deletes
          ? null
          : widget.work,
      busyLabel: widget.busyLabel,
      status: _status,
      haptic: !widget.deletes,
      focusNode: _confirm,
      autofocus: !widget.deletes,
      onPressed: _run,
    );
    // The button sizes its busy mark by what is around it.
    final sized = widget.busyLabel == null
        ? button
        : IconTheme.merge(
            data: IconThemeData(
              size: widget.style.iconSize ?? NamaaIconSize.sm,
            ),
            child: button,
          );
    final hover = widget.onConfirmHover;
    return hover == null
        ? sized
        : MouseRegion(
            onEnter: (_) => hover(true),
            onExit: (_) => hover(false),
            child: sized,
          );
  }

  Widget _no({required bool expand}) => NamaaButton(
    key: widget.cancelKey,
    label: widget.cancelLabel,
    kind: NamaaButtonKind.secondary,
    expand: expand,
    focusNode: _cancel,
    autofocus: widget.deletes,
    onPressed: () {
      if (!_locked) _close();
    },
  );

  /// The description, or what the owner says in its place.
  Widget? _sentence(TextStyle style, TextAlign align) {
    final now = widget.now?.value;
    if (now == null) {
      final words = widget.description;
      return words == null ? null : Text(words, textAlign: align, style: style);
    }
    return SizedBox(
      width: double.infinity,
      child: ConstrainedBox(
        key: widget.descriptionKey,
        constraints: BoxConstraints(minHeight: now.room ?? 0),
        child: Semantics(
          container: true,
          liveRegion: true,
          child: DefaultTextStyle(
            style: style,
            textAlign: align,
            child: now.description,
          ),
        ),
      ),
    );
  }

  Widget _mobile(BuildContext context) {
    final colors = NamaaColors.of(context);
    return NamaaScroll(
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: NamaaSpace.s2),
            child: SizedBox(
              width: NamaaMobile.sheetHandle,
              height: NamaaMobile.sheetHandleHeight,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.glassLine,
                  borderRadius: BorderRadius.circular(
                    NamaaMobile.sheetHandleHeight,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding:
                widget.style.padding ??
                const EdgeInsets.fromLTRB(
                  NamaaSpace.s4,
                  32,
                  NamaaSpace.s4,
                  NamaaSpace.s4,
                ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: NamaaSpace.s2,
              children: [
                if (widget.picture != null)
                  SizedBox.square(
                    dimension: NamaaMobile.dialogPicture,
                    child: widget.picture,
                  )
                else if (_hasIcon)
                  _circle(
                    context,
                    NamaaMobile.dialogCircle,
                    NamaaIconSize.tile,
                  ),
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: widget.style
                      .words(NamaaText.title2)
                      .copyWith(color: colors.text),
                ),
                ?_sentence(
                  NamaaText.body.copyWith(color: colors.text2),
                  TextAlign.center,
                ),
                if (_problem != null)
                  NamaaProblemWords(_problem!, style: NamaaText.body),
                const SizedBox(height: NamaaSpace.s2),
                _yes(expand: true),
                _no(expand: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _desktop(BuildContext context) {
    final colors = NamaaColors.of(context);
    final picture = widget.picture;
    final words = [
      Text(
        widget.title,
        style: widget.style
            .words(NamaaText.title3)
            .copyWith(color: colors.text),
      ),
      ?_sentence(
        NamaaText.small.copyWith(color: colors.text2),
        TextAlign.start,
      ),
    ];
    return NamaaScroll(
      padding: widget.style.padding ?? const EdgeInsets.all(NamaaSpace.s4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: NamaaSpace.s1,
        children: [
          if (_hasIcon)
            Padding(
              padding: const EdgeInsets.only(bottom: NamaaSpace.s2),
              child: _circle(
                context,
                NamaaDesktop.dialogCircle,
                NamaaIconSize.md,
              ),
            ),
          if (picture == null)
            ...words
          else
            Row(
              spacing: NamaaSpace.s3,
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: NamaaSpace.s1,
                    children: words,
                  ),
                ),
                SizedBox.square(
                  dimension: NamaaDesktop.dialogPicture,
                  child: picture,
                ),
              ],
            ),
          if (_problem != null) NamaaProblemWords(_problem!),
          Padding(
            padding: EdgeInsets.only(
              top: picture == null
                  ? NamaaSpace.s3 - NamaaSpace.s1
                  : NamaaSpace.s3,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: NamaaSpace.s2,
                runSpacing: NamaaSpace.s2,
                children: [_no(expand: false), _yes(expand: false)],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
