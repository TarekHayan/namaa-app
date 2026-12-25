import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_glass.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_scroll.dart';
import 'package:namaa/app/widgets/namaa_words.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// The room that a floating element of the mobile design leaves below it.
///
/// The three buttons of Android need their whole height. The line of an iPhone
/// floats above the content, so nothing is added for it.
double namaaSystemBar(BuildContext context) {
  final bottom = MediaQuery.viewPaddingOf(context).bottom;
  return bottom > 40 ? bottom : 0;
}

bool _hidingKeyboard = false;

/// Hides the phone keyboard and waits until it is gone. False when something
/// else is waiting for that already, so two quick presses open one thing.
Future<bool> namaaHideKeyboard(BuildContext context) async {
  if (_hidingKeyboard) return false;
  final view = View.of(context);
  FocusManager.instance.primaryFocus?.unfocus();
  final waited = Stopwatch()..start();
  _hidingKeyboard = true;
  try {
    while (view.viewInsets.bottom > 0 && waited.elapsedMilliseconds < 1000) {
      await WidgetsBinding.instance.endOfFrame;
    }
  } finally {
    _hidingKeyboard = false;
  }
  return true;
}

/// Opens the glass panel that rises from the bottom in the mobile design.
Future<T?> showNamaaSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
  WidgetBuilder? footer,

  /// Its padding is around the content, its width is the most it takes, and its
  /// text is the title.
  NamaaStyle style = const NamaaStyle(),
}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  final tint = NamaaTint.carry(context);
  if (!await namaaHideKeyboard(context) || !navigator.mounted) return null;
  return navigator.push(
    _SheetRoute<T>(
      title: title,
      builder: builder,
      footer: footer,
      style: style,
      themes: themes,
      tint: tint,
      closeLabel: context.mounted ? NamaaStrings.of(context).close : title,
      scrim: context.mounted ? NamaaColors.of(context).scrim : null,
      still: context.mounted && MediaQuery.disableAnimationsOf(context),
    ),
  );
}

class _SheetRoute<T> extends PopupRoute<T> {
  _SheetRoute({
    required this.title,
    required this.builder,
    required this.footer,
    required this.style,
    required this.themes,
    required this.tint,
    required this.closeLabel,
    required this.scrim,
    required this.still,
  });

  final String title;
  final WidgetBuilder builder;
  final WidgetBuilder? footer;
  final NamaaStyle style;
  final CapturedThemes themes;
  final Widget Function(Widget child) tint;
  final String closeLabel;
  final Color? scrim;
  final bool still;

  @override
  Color? get barrierColor => scrim;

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
  ) => themes.wrap(
    tint(
      _Sheet(
        title: title,
        builder: builder,
        footer: footer,
        style: style,
        route: animation,
      ),
    ),
  );
}

class _Sheet extends StatefulWidget {
  const _Sheet({
    required this.title,
    required this.builder,
    required this.footer,
    required this.style,
    required this.route,
  });

  final String title;
  final WidgetBuilder builder;
  final WidgetBuilder? footer;
  final NamaaStyle style;
  final Animation<double> route;

  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> with SingleTickerProviderStateMixin {
  /// How far the finger has pulled the sheet, in pixels.
  late final AnimationController _drag = AnimationController.unbounded(
    vsync: this,
  );
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: widget.route,
    curve: NamaaMotion.easeEnter,
    reverseCurve: NamaaMotion.easeExit.flipped,
  );
  bool _dragging = false;
  bool _passed = false;

  @override
  void dispose() {
    _curve.dispose();
    _drag.dispose();
    super.dispose();
  }

  void _start(DragStartDetails _) {
    _drag.stop();
    setState(() => _dragging = true);
  }

  void _move(DragUpdateDetails details) {
    _drag.value = (_drag.value + details.delta.dy).clamp(0.0, double.infinity);
    final passed = _drag.value > NamaaMobile.dragToClose;
    if (passed != _passed) {
      _passed = passed;
      NamaaHaptics.tick(context);
    }
  }

  void _end(DragEndDetails details) {
    setState(() => _dragging = false);
    final flung = (details.primaryVelocity ?? 0) > 700;
    if (_drag.value > NamaaMobile.dragToClose || flung) {
      Navigator.of(context).pop();
      return;
    }
    _passed = false;
    _drag.animateTo(
      0,
      duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
      curve: NamaaMotion.easeEnter,
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final colors = style.holding(NamaaColors.of(context));
    final media = MediaQuery.of(context);
    final indicator = media.viewPadding.bottom - namaaSystemBar(context);
    final keyboard = media.viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        NamaaMobile.sheetGap,
        media.viewPadding.top,
        NamaaMobile.sheetGap,
        NamaaMobile.sheetGap +
            (keyboard > 0 ? keyboard : namaaSystemBar(context)),
      ),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: AnimatedBuilder(
          animation: Listenable.merge([_curve, _drag]),
          builder: (context, child) {
            final closing = widget.route.status == AnimationStatus.reverse;
            final away = 1 - _curve.value;
            return Transform.translate(
              offset: Offset(
                0,
                _drag.value +
                    away *
                        (closing
                            ? NamaaMobile.sheetFall
                            : NamaaMobile.sheetRise),
              ),
              child: child,
            );
          },
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: style.width ?? NamaaMobile.sheetMaxWidth,
              maxHeight: media.size.height - NamaaMobile.sheetMaxGap,
            ),
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              label: widget.title,
              child: NamaaGlass(
                radius: NamaaRadius.lg,
                style: style,
                reveal: _curve,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onVerticalDragStart: _start,
                  onVerticalDragUpdate: _move,
                  onVerticalDragEnd: _end,
                  child: Material(
                    type: MaterialType.transparency,
                    child: NamaaWords(
                      child: Padding(
                        padding: EdgeInsets.only(
                          bottom: indicator > NamaaSpace.s3
                              ? indicator
                              : NamaaSpace.s3,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(
                                top: NamaaSpace.s2,
                              ),
                              child: Center(
                                child: AnimatedContainer(
                                  duration: NamaaMotion.of(
                                    context,
                                    NamaaMotion.fastEnter,
                                  ),
                                  curve: NamaaMotion.easeEnter,
                                  width: _dragging
                                      ? NamaaMobile.sheetHandleDragged
                                      : NamaaMobile.sheetHandle,
                                  height: NamaaMobile.sheetHandleHeight,
                                  decoration: BoxDecoration(
                                    color: _dragging
                                        ? colors.text
                                        : colors.glassLine,
                                    borderRadius: BorderRadius.circular(
                                      NamaaMobile.sheetHandleHeight,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            _header(context, colors),
                            Flexible(
                              child: NamaaScroll(
                                padding:
                                    style.padding ??
                                    const EdgeInsets.symmetric(
                                      horizontal: NamaaSpace.s3,
                                    ),
                                child: Builder(builder: widget.builder),
                              ),
                            ),
                            if (widget.footer != null)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  NamaaSpace.s3,
                                  NamaaSpace.s3,
                                  NamaaSpace.s3,
                                  0,
                                ),
                                child: Builder(builder: widget.footer!),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, NamaaColors colors) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(
      NamaaSpace.s3 + NamaaSpace.s2,
      NamaaSpace.s2,
      12,
      NamaaSpace.s2,
    ),
    child: Row(
      spacing: NamaaSpace.s2,
      children: [
        Expanded(
          child: Text(
            widget.title,
            style: widget.style
                .words(NamaaText.title2)
                .copyWith(color: colors.text),
          ),
        ),
        NamaaIconButton(
          icon: const NamaaIcon(PhosphorIconsLight.x),
          label: NamaaStrings.of(context).close,
          small: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
  );
}
