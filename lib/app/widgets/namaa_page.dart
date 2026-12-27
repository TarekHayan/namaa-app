import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_glass_tokens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_command_menu.dart';
import 'package:namaa/app/widgets/namaa_field.dart';
import 'package:namaa/app/widgets/namaa_glass.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_nudge.dart';
import 'package:namaa/app/widgets/namaa_pressable.dart';
import 'package:namaa/app/widgets/namaa_scroll.dart';
import 'package:namaa/app/widgets/namaa_sheet.dart';
import 'package:namaa/app/widgets/namaa_shell.dart';
import 'package:namaa/app/widgets/namaa_strike.dart';
import 'package:namaa/app/widgets/namaa_surface.dart';
import 'package:namaa/app/widgets/namaa_tip.dart';
import 'package:namaa/app/widgets/namaa_window.dart';
import 'package:namaa/app/widgets/namaa_words.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// A button at the end of the top bar.
@immutable
class NamaaPageAction {
  const NamaaPageAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
}

/// A page with its top bar. The bar floats, and turns to glass while the
/// content passes below it. On mobile the title scrolls away with the page.
class NamaaPage extends StatefulWidget {
  const NamaaPage({
    super.key,
    required this.title,
    this.done,
    this.onBack,
    this.actions = const [],
    this.commands = const [],
    this.search,
    this.reading = false,
    this.bar,
    this.aside,
    this.style = const NamaaStyle(),
    this.barStyle = const NamaaStyle(),
    required this.child,
    this.lists = const [],
  });

  final String title;

  /// For a page about something that can be finished: a line crosses its
  /// title on mobile when it is done.
  final bool? done;

  /// Adds the back button.
  final VoidCallback? onBack;

  /// Buttons on desktop. Mobile has room for one: more than one, or one with
  /// [commands], go into the menu of the three dots.
  final List<NamaaPageAction> actions;

  /// Go into the menu of the three dots.
  final List<NamaaCommand> commands;

  /// A search field: in the bar on desktop, below the title on mobile.
  final Widget? search;

  /// Narrower on desktop, for text.
  final bool reading;

  /// Floats at the bottom on mobile in place of the dock, for the button that
  /// saves. The shell hides the dock with `hidesDock`.
  final Widget? bar;

  /// Stays beside [child] on desktop while it scrolls, and goes above it in a
  /// narrow window.
  final Widget? aside;

  /// Its color is behind the whole page, its text is the title, its padding is
  /// the room at both sides, and its width is the most the content takes on
  /// desktop. `NamaaTint` changes what opens above the page too.
  final NamaaStyle style;

  /// The pieces of the top bar and [bar]. With a color of their own they always
  /// show it.
  final NamaaStyle barStyle;
  final Widget child;

  /// Slivers below [child], such as [NamaaRowGroup.long]. [child] is built as a
  /// whole, so what can be long goes here.
  final List<Widget> lists;

  @override
  State<NamaaPage> createState() => _NamaaPageState();
}

class _NamaaPageState extends State<NamaaPage>
    with SingleTickerProviderStateMixin {
  final NamaaScrollController _scroll = NamaaScrollController();
  late final AnimationController _lift = AnimationController(
    vsync: this,
    duration: NamaaMotion.fastEnter,
  );
  late final CurvedAnimation _glass = CurvedAnimation(
    parent: _lift,
    curve: NamaaMotion.easeEnter,
    reverseCurve: NamaaMotion.easeEnter,
  );
  final GlobalKey _aside = GlobalKey();
  Listenable? _again;
  int _backs = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _lift.duration = NamaaMotion.of(context, NamaaMotion.fastEnter);
    final again = NamaaShell.samePlaceOf(context);
    if (again != _again) {
      _again?.removeListener(_toTop);
      _again = again?..addListener(_toTop);
    }
  }

  @override
  void didUpdateWidget(NamaaPage old) {
    super.didUpdateWidget(old);
    // In a narrow window the new part opens above what is on the screen.
    if (old.aside == null &&
        widget.aside != null &&
        !NamaaDevice.isMobile(context) &&
        MediaQuery.sizeOf(context).width < NamaaDesktop.asideFrom) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _toTop();
      });
    }
  }

  @override
  void dispose() {
    _again?.removeListener(_toTop);
    _glass.dispose();
    _lift.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toTop() {
    if (!_scroll.hasClients) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _scroll.jumpTo(0);
    } else {
      _scroll.animateTo(
        0,
        duration: NamaaMotion.baseEnter,
        curve: NamaaMotion.easeEnter,
      );
    }
  }

  bool _onScroll(ScrollNotification note) {
    if (note.depth != 0 || note.metrics.axis != Axis.vertical) return false;
    final from = NamaaDevice.isMobile(context)
        ? NamaaMobile.veilFrom
        : NamaaDesktop.titleLifts;
    final lifted = note.metrics.pixels > from;
    // Every move of the finger comes here, and starting again holds it back.
    if (lifted != _lift.isForwardOrCompleted) {
      lifted ? _lift.forward() : _lift.reverse();
    }
    return false;
  }

  void _back() {
    setState(() => _backs++);
    widget.onBack!();
  }

  /// Everything behind the three dots.
  List<NamaaCommand> _menu({required bool mobile}) => [
    if (mobile && widget.actions.length + widget.commands.length > 1)
      for (final action in widget.actions)
        NamaaCommand(
          label: action.label,
          icon: action.icon,
          onRun: action.onPressed,
        ),
    ...widget.commands,
  ];

  @override
  Widget build(BuildContext context) {
    final colors = widget.style.holding(NamaaColors.of(context));
    return ColoredBox(
      color: colors.bg,
      child: NamaaColorScope.part(
        context,
        colors: colors,
        child: NamaaWords(
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: BackdropGroup(
              child: Builder(
                builder: (context) => NamaaDevice.isMobile(context)
                    ? _mobile(context)
                    : _desktop(context),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// When the pieces of the bar show their glass.
  Animation<double> get _barGlass =>
      widget.barStyle.color == null ? _glass : kAlwaysCompleteAnimation;

  double _side(double approved) => switch (widget.style.padding) {
    null => approved,
    final padding => padding.horizontal / 2,
  };

  /// [NamaaPage.lists] between the sides of the page, and the room below them.
  List<Widget> _lists(EdgeInsetsGeometry sides, double end) => [
    if (widget.lists.isNotEmpty) ...[
      for (final list in widget.lists)
        SliverPadding(padding: sides, sliver: list),
      SliverPadding(padding: EdgeInsets.only(bottom: end)),
    ],
  ];

  Widget _backButton() => _BarButton(
    icon: NamaaNudgeArrow(play: _backs, back: true),
    label: NamaaStrings.of(context).back,
    glass: _barGlass,
    style: widget.barStyle,
    onTap: _back,
  );

  Widget _dots(List<NamaaCommand> menu) => Builder(
    builder: (context) => _BarButton(
      icon: const NamaaIcon(PhosphorIconsLight.dotsThree),
      label: NamaaStrings.of(context).moreActions,
      glass: _barGlass,
      style: widget.barStyle,
      onTap: () => openNamaaMenu(
        context,
        menu,
        keyboard: NamaaKeyboardMode.active.value,
      ),
    ),
  );

  Widget _action(NamaaPageAction action) => _BarButton(
    icon: NamaaIcon(action.icon),
    label: action.label,
    glass: _barGlass,
    style: widget.barStyle,
    onTap: action.onPressed,
  );

  Widget _mobile(BuildContext context) {
    final side = _side(NamaaSpace.s3);
    final titleStyle = widget.style
        .words(NamaaText.title1)
        .copyWith(color: NamaaColors.of(context).text);
    final top = MediaQuery.viewPaddingOf(context).top;
    final menu = _menu(mobile: true);
    final bottom = namaaSystemBar(context) > 0
        ? NamaaMobile.dockBottomButtons
        : NamaaMobile.dockBottom;
    return Stack(
      children: [
        Positioned.fill(
          child: NamaaScroll(
            controller: _scroll,
            padding: EdgeInsets.fromLTRB(
              side,
              top + NamaaMobile.topBar + NamaaSpace.s2,
              side,
              widget.lists.isEmpty ? NamaaMobile.pageEnd : 0,
            ),
            lists: _lists(
              EdgeInsets.symmetric(horizontal: side),
              NamaaMobile.pageEnd,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.6,
                    child: widget.done == null
                        ? Text(widget.title, style: titleStyle)
                        : NamaaStrike(
                            widget.title,
                            done: widget.done!,
                            style: titleStyle,
                          ),
                  ),
                ),
                const SizedBox(height: NamaaSpace.s3),
                if (widget.search != null) ...[
                  widget.search!,
                  const SizedBox(height: NamaaSpace.s3),
                ],
                NamaaBottomCover(
                  height: bottom + NamaaMobile.dock,
                  child: widget.child,
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: top + NamaaSpace.s2,
          child: _ClockVeil(show: _glass),
        ),
        if (widget.bar != null)
          Positioned(
            left: NamaaSpace.s3,
            right: NamaaSpace.s3,
            bottom: bottom,
            child: _Entering(
              from: const Offset(0, 20),
              builder: (context, shown) => NamaaGlass(
                kind: NamaaGlassKind.bar,
                shared: true,
                radius: NamaaRadius.md + NamaaSpace.s2,
                style: widget.barStyle,
                reveal: shown,
                child: Padding(
                  padding: const EdgeInsets.all(NamaaSpace.s2),
                  child: widget.bar,
                ),
              ),
            ),
          ),
        Positioned(
          top: top,
          left: NamaaSpace.s3,
          right: NamaaSpace.s3,
          height: NamaaMobile.topBar,
          child: Row(
            spacing: NamaaSpace.s2,
            children: [
              SizedBox(
                width: NamaaMobile.round,
                child: widget.onBack == null ? null : _backButton(),
              ),
              const Spacer(),
              SizedBox(
                width: NamaaMobile.round,
                child: menu.isNotEmpty
                    ? _dots(menu)
                    : widget.actions.isNotEmpty
                    ? _action(widget.actions.first)
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _desktop(BuildContext context) {
    final menu = _menu(mobile: false);
    return LayoutBuilder(
      builder: (context, box) {
        final window = MediaQuery.sizeOf(context).width;
        final side = _side(
          window < NamaaDesktop.narrowBelow
              ? NamaaSpace.s3
              : NamaaDesktop.pageSide,
        );
        final aside = widget.aside;
        final beside = aside != null && window >= NamaaDesktop.asideFrom;
        final most =
            (widget.style.width ??
                (widget.reading && !beside
                    ? NamaaDesktop.textMax
                    : NamaaDesktop.contentMax)) +
            side * 2;
        // From the edge of the page to its content.
        final edge = math.max(0.0, (box.maxWidth - most) / 2) + side;
        final card = aside == null
            ? null
            : KeyedSubtree(
                key: _aside,
                child: _Entering(
                  from: Offset(
                    Directionality.of(context) == TextDirection.rtl ? -20 : 20,
                    0,
                  ),
                  builder: (context, shown) =>
                      FadeTransition(opacity: shown, child: aside),
                ),
              );
        return Stack(
          children: [
            Positioned.fill(
              child: Scrollbar(
                controller: _scroll,
                child: NamaaScroll(
                  controller: _scroll,
                  lists: _lists(
                    EdgeInsetsDirectional.only(
                      start: edge,
                      end:
                          edge +
                          (beside ? NamaaDesktop.aside + NamaaSpace.s4 : 0),
                    ),
                    NamaaSpace.s5,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: most),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          side,
                          NamaaDesktop.topBar + NamaaSpace.s2,
                          side,
                          widget.lists.isEmpty ? NamaaSpace.s5 : 0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (!beside && card != null)
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: NamaaSpace.s4,
                                ),
                                child: card,
                              ),
                            Padding(
                              padding: EdgeInsetsDirectional.only(
                                end: beside
                                    ? NamaaDesktop.aside + NamaaSpace.s4
                                    : 0,
                              ),
                              child: widget.child,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (beside)
              PositionedDirectional(
                top: NamaaDesktop.topBar + NamaaSpace.s2,
                bottom: 0,
                end: edge,
                width: NamaaDesktop.aside,
                child: NamaaScroll(
                  padding: const EdgeInsets.only(bottom: NamaaSpace.s5),
                  child: card!,
                ),
              ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: NamaaDesktop.topBar,
              child: Stack(
                children: [
                  const Positioned.fill(child: NamaaWindowDragArea()),
                  Padding(
                    padding: EdgeInsetsDirectional.only(
                      start: NamaaSpace.s4,
                      end: NamaaWindow.macButtonsAtEnd(context)
                          ? NamaaDesktop.macButtons
                          : 12,
                    ),
                    child: Row(
                      spacing: NamaaSpace.s2,
                      children: [
                        if (widget.onBack != null) _backButton(),
                        Expanded(
                          child: IgnorePointer(
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: _DesktopTitle(
                                widget.title,
                                glass: _barGlass,
                                style: widget.barStyle,
                                words: widget.style.words(NamaaText.title3),
                              ),
                            ),
                          ),
                        ),
                        if (widget.search != null)
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: math.min(
                                NamaaDesktop.searchMax,
                                box.maxWidth / 3,
                              ),
                            ),
                            child: NamaaBarGlass(
                              shown: _glass,
                              child: widget.search!,
                            ),
                          ),
                        for (final action in widget.actions) _action(action),
                        if (menu.isNotEmpty) _dots(menu),
                        if (NamaaWindowButtons.shows(context))
                          Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start: NamaaSpace.s2,
                            ),
                            child: NamaaGlass(
                              kind: NamaaGlassKind.bar,
                              shared: true,
                              radius: NamaaRadius.md,
                              style: widget.barStyle,
                              reveal: _barGlass,
                              keepsContent: true,
                              child: const Padding(
                                padding: EdgeInsets.all(2),
                                child: NamaaWindowButtons(),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Moves [builder] into its place once.
class _Entering extends StatefulWidget {
  const _Entering({required this.from, required this.builder});

  final Offset from;
  final Widget Function(BuildContext context, Animation<double> shown) builder;

  @override
  State<_Entering> createState() => _EnteringState();
}

class _EnteringState extends State<_Entering>
    with SingleTickerProviderStateMixin {
  late final AnimationController _in = AnimationController(
    vsync: this,
    duration: NamaaMotion.baseEnter,
  );
  late final CurvedAnimation _shown = CurvedAnimation(
    parent: _in,
    curve: NamaaMotion.easeEnter,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _in.value = 1;
    } else if (_in.isDismissed) {
      _in.forward();
    }
  }

  @override
  void dispose() {
    _shown.dispose();
    _in.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _shown,
    builder: (context, child) => Transform.translate(
      offset: widget.from * (1 - _shown.value),
      child: child,
    ),
    child: widget.builder(context, _shown),
  );
}

class _DesktopTitle extends StatelessWidget {
  const _DesktopTitle(
    this.text, {
    required this.glass,
    required this.style,
    required this.words,
  });

  final String text;
  final Animation<double> glass;
  final NamaaStyle style;
  final TextStyle words;

  @override
  Widget build(BuildContext context) => NamaaGlass(
    kind: NamaaGlassKind.bar,
    shared: true,
    radius: NamaaRadius.md,
    style: style,
    reveal: glass,
    keepsContent: true,
    child: Container(
      height: NamaaDesktop.field,
      padding: const EdgeInsets.symmetric(horizontal: NamaaSpace.s3),
      child: Center(
        widthFactor: 1,
        child: Semantics(
          header: true,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: words.copyWith(
                color: style.holding(NamaaColors.of(context)).text,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Always glass on mobile. On desktop only while the content passes below.
class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.icon,
    required this.label,
    required this.glass,
    required this.style,
    required this.onTap,
  });

  final Widget icon;
  final String label;
  final Animation<double> glass;
  final NamaaStyle style;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final colors = style.holding(NamaaColors.of(context));
    final size = mobile ? NamaaMobile.round : NamaaDesktop.round;
    return NamaaPressable(
      enabled: onTap != null,
      onTap: onTap,
      label: label,
      corners: style.corners,
      builder: (context, state) => NamaaTip(
        text: label,
        visible: !mobile && (state.hovered || state.ringed),
        child: NamaaGlass(
          kind: NamaaGlassKind.bar,
          shared: true,
          radius: size / 2,
          style: style,
          reveal: mobile ? kAlwaysCompleteAnimation : glass,
          keepsContent: true,
          child: NamaaSurface(
            color: state.pick(
              normal: colors.fill.withValues(alpha: 0),
              hover: colors.fill,
              press: mobile ? colors.softPress : colors.softHover,
              disabled: colors.fill.withValues(alpha: 0),
            ),
            corners: style.cornersOr(NamaaRadius.md),
            child: SizedBox.square(
              dimension: size,
              child: IconTheme.merge(
                data: IconThemeData(
                  size:
                      style.iconSize ??
                      (mobile ? NamaaIconSize.md : NamaaIconSize.sm),
                  color: state.enabled ? colors.text : colors.text3,
                ),
                child: Center(child: icon),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Keeps the clock of the phone readable while the page scrolls below it.
class _ClockVeil extends StatelessWidget {
  const _ClockVeil({required this.show});

  final Animation<double> show;

  @override
  Widget build(BuildContext context) {
    final color = NamaaColors.of(context).bg;
    final solid = NamaaGlass.isSolid(context);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: show,
        builder: (context, _) {
          final t = show.value.clamp(0.0, 1.0);
          if (t == 0) return const SizedBox.shrink();
          return ClipRect(
            child: BackdropFilter(
              enabled: !solid,
              filter: ui.ImageFilter.blur(
                sigmaX: NamaaGlassTokens.barBlur,
                sigmaY: NamaaGlassTokens.barBlur,
              ),
              child: CustomPaint(
                size: Size.infinite,
                painter: _VeilPainter(
                  color.withValues(alpha: solid ? t : 0.8),
                  shown: solid ? null : t,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _VeilPainter extends CustomPainter {
  _VeilPainter(this.color, {required this.shown});

  final Color color;

  /// Fades the blur with the color. A second blur for the fade would make the
  /// device copy the screen again. Null when there is no blur: the painter is
  /// then in the layer of the page, and would fade that.
  final double? shown;

  /// The part from the top that does not fade.
  static const double _full = 0.6;

  static LinearGradient _fade(Color color) => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: const [_full, 1],
    colors: [color, color.withValues(alpha: 0)],
  );

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    canvas.drawRect(box, Paint()..shader = _fade(color).createShader(box));
    final shown = this.shown;
    if (shown == null) return;
    final mask = _fade(const Color(0xFF000000).withValues(alpha: shown));
    canvas.drawRect(
      box,
      Paint()
        ..shader = mask.createShader(box)
        ..blendMode = BlendMode.dstIn,
    );
  }

  @override
  bool shouldRepaint(_VeilPainter old) =>
      old.color != color || old.shown != shown;
}
