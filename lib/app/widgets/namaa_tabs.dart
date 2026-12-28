import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_pressable.dart';
import 'package:namaa/app/widgets/namaa_surface.dart';
import 'package:namaa/app/widgets/namaa_tag.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

@immutable
class NamaaTab {
  const NamaaTab(this.label, {this.count = 0, this.enabled = true});

  final String label;
  final int count;
  final bool enabled;
}

/// Switches between the parts of one screen, or filters a list. From two tabs
/// to nine.
class NamaaTabs extends StatefulWidget {
  const NamaaTabs({
    super.key,
    required this.tabs,
    required this.selected,
    required this.onChanged,
    this.style = const NamaaStyle(),
  });

  final List<NamaaTab> tabs;
  final int selected;
  final ValueChanged<int> onChanged;

  /// Its accent is the marker of the chosen tab. Its padding, height and text
  /// are those of each tab.
  final NamaaStyle style;

  @override
  State<NamaaTabs> createState() => _NamaaTabsState();
}

class _NamaaTabsState extends State<NamaaTabs>
    with SingleTickerProviderStateMixin {
  final ScrollController _scroll = ScrollController();
  final FocusNode _focus = FocusNode();
  late final AnimationController _slide = AnimationController(
    vsync: this,
    duration: NamaaMotion.baseEnter,
    value: 1,
  );
  late List<GlobalKey> _keys = _newKeys();
  late int _from = widget.selected;
  bool _ringed = false;
  bool _before = false;
  bool _after = false;

  List<GlobalKey> _newKeys() => [for (final _ in widget.tabs) GlobalKey()];

  @override
  void initState() {
    super.initState();
    NamaaKeyboardMode.active.addListener(_onFocus);
    _focus.addListener(_onFocus);
    WidgetsBinding.instance.addPostFrameCallback((_) => _center(jump: true));
  }

  @override
  void didUpdateWidget(NamaaTabs old) {
    super.didUpdateWidget(old);
    if (old.tabs.length != widget.tabs.length) {
      _keys = _newKeys();
      _from = widget.selected;
    }
    if (old.selected != widget.selected) {
      _from = math.min(old.selected, widget.tabs.length - 1);
      _slide
        ..duration = NamaaMotion.of(context, NamaaMotion.baseEnter)
        ..forward(from: 0);
      WidgetsBinding.instance.addPostFrameCallback((_) => _center());
    }
  }

  @override
  void dispose() {
    NamaaKeyboardMode.active.removeListener(_onFocus);
    _focus.dispose();
    _slide.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onFocus() {
    final ringed = _focus.hasFocus && NamaaKeyboardMode.active.value;
    if (ringed != _ringed) setState(() => _ringed = ringed);
  }

  /// The chosen tab goes to the middle by itself.
  void _center({bool jump = false}) {
    if (!mounted) return;
    final tab = _keys[widget.selected].currentContext;
    if (tab == null) return;
    unawaited(
      _scroll.position.ensureVisible(
        tab.findRenderObject()!,
        alignment: 0.5,
        duration: jump
            ? Duration.zero
            : NamaaMotion.of(context, NamaaMotion.baseEnter),
        curve: NamaaMotion.easeEnter,
      ),
    );
  }

  bool _onMetrics(ScrollMetrics metrics) {
    final before = metrics.extentBefore > 2;
    final after = metrics.extentAfter > 2;
    if (before != _before || after != _after) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() {
          _before = before;
          _after = after;
        });
      });
    }
    return false;
  }

  void _page(int way) {
    final position = _scroll.position;
    final to = (position.pixels + way * position.viewportDimension * 0.7).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (MediaQuery.disableAnimationsOf(context)) {
      position.jumpTo(to);
    } else {
      position.animateTo(
        to,
        duration: NamaaMotion.baseEnter,
        curve: NamaaMotion.easeEnter,
      );
    }
  }

  void _onWheel(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    final delta = event.scrollDelta;
    final position = _scroll.position;
    if (delta.dy.abs() <= delta.dx.abs() || position.maxScrollExtent <= 0) {
      return;
    }
    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      position.jumpTo(
        (position.pixels + delta.dy).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        ),
      );
    });
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final count = widget.tabs.length;
    var (at, step) = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowRight => (
        widget.selected + (rtl ? -1 : 1),
        rtl ? -1 : 1,
      ),
      LogicalKeyboardKey.arrowLeft => (
        widget.selected + (rtl ? 1 : -1),
        rtl ? 1 : -1,
      ),
      LogicalKeyboardKey.home => (0, 1),
      LogicalKeyboardKey.end => (count - 1, -1),
      _ => (null, 0),
    };
    if (at == null) return KeyEventResult.ignored;
    for (var i = 0; i < count; i++) {
      at = at! % count;
      if (widget.tabs[at].enabled) break;
      at += step;
    }
    if (at != widget.selected) widget.onChanged(at!);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final style = widget.style;
    final colors = style.filled(NamaaColors.of(context));
    final corners = style.innerCorners(
      NamaaRadius.md,
      NamaaSpace.s1,
      Directionality.of(context),
    );
    Widget strip(double minWidth) => ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (box) => _fade(box, Directionality.of(context)),
      child: NotificationListener<ScrollMetricsNotification>(
        onNotification: (note) => _onMetrics(note.metrics),
        child: NotificationListener<ScrollUpdateNotification>(
          onNotification: (note) => _onMetrics(note.metrics),
          child: Listener(
            onPointerSignal: mobile ? null : _onWheel,
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context)
                  .copyWith(scrollbars: false),
              child: SingleChildScrollView(
                controller: _scroll,
                primary: false,
                scrollDirection: Axis.horizontal,
                child: AnimatedBuilder(
                  animation: _slide,
                  builder: (context, _) => _TabLine(
                    minWidth: minWidth,
                    from: _from,
                    to: widget.selected,
                    t: NamaaMotion.easeEnter.transform(_slide.value),
                    direction: Directionality.of(context),
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.primary,
                          borderRadius: corners,
                        ),
                      ),
                      for (final (i, tab) in widget.tabs.indexed)
                        KeyedSubtree(
                          key: _keys[i],
                          child: _TabFace(
                            tab: tab,
                            selected: i == widget.selected,
                            ringed: _ringed && i == widget.selected,
                            style: style,
                            corners: corners,
                            onTap: () {
                              if (i != widget.selected) widget.onChanged(i);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final box = DecoratedBox(
      decoration: BoxDecoration(
        color: colors.fill,
        borderRadius: style.cornersOr(NamaaRadius.md),
        border: style.line == null
            ? null
            : Border.all(
                color: style.line!,
                width: style.lineWidth ?? NamaaLine.border,
              ),
      ),
      child: NamaaColorScope.part(
        context,
        colors: colors,
        child: Padding(
          padding: const EdgeInsets.all(NamaaSpace.s1),
          child: Stack(
            alignment: AlignmentDirectional.centerStart,
            children: [
              ClipRRect(
                borderRadius: corners,
                child: mobile
                    ? LayoutBuilder(builder: (_, box) => strip(box.maxWidth))
                    : strip(0),
              ),
              if (!mobile) ...[
                PositionedDirectional(
                  start: 0,
                  child: _Arrow(
                    back: true,
                    visible: _before,
                    onTap: () => _page(-1),
                  ),
                ),
                PositionedDirectional(
                  end: 0,
                  child: _Arrow(
                    back: false,
                    visible: _after,
                    onTap: () => _page(1),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    return Focus(
      focusNode: _focus,
      onKeyEvent: _onKey,
      child: mobile
          ? box
          : Align(
              alignment: AlignmentDirectional.centerStart,
              heightFactor: 1,
              child: box,
            ),
    );
  }

  /// The letters fade in the last 40 pixels where more tabs wait.
  Shader _fade(Rect box, TextDirection direction) {
    const clear = Color(0x00000000);
    const full = Color(0xFF000000);
    final edge = (40 / math.max(80, box.width)).clamp(0.0, 0.5);
    return LinearGradient(
      begin: AlignmentDirectional.centerStart,
      end: AlignmentDirectional.centerEnd,
      stops: [0, edge, 1 - edge, 1],
      colors: [_before ? clear : full, full, full, _after ? clear : full],
    ).createShader(box, textDirection: direction);
  }
}

class _TabFace extends StatelessWidget {
  const _TabFace({
    required this.tab,
    required this.selected,
    required this.ringed,
    required this.style,
    required this.corners,
    required this.onTap,
  });

  final NamaaTab tab;
  final bool selected;
  final bool ringed;
  final NamaaStyle style;
  final BorderRadiusGeometry corners;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final mobile = NamaaDevice.isMobile(context);
    final colors = NamaaColors.of(context);
    return NamaaPressable(
      enabled: tab.enabled,
      onTap: onTap,
      selected: selected,
      canFocus: false,
      minTouch: false,
      scale: 1,
      builder: (context, state) {
        final color = !state.enabled
            ? colors.text3
            : selected
            ? colors.onPrimary
            : colors.text2;
        return CustomPaint(
          foregroundPainter: ringed
              ? NamaaRingPainter(
                  color: colors.onPrimary,
                  radius: NamaaRadius.md,
                  corners: style.corners == null
                      ? null
                      : corners.resolve(Directionality.of(context)),
                  gap: -NamaaLine.focus * 2,
                )
              : null,
          child: NamaaSurface(
            color: selected
                ? null
                : state.pick(
                    normal: colors.softHover.withValues(alpha: 0),
                    hover: colors.softHover,
                    press: colors.softPress,
                    disabled: colors.softHover.withValues(alpha: 0),
                  ),
            line: state.enabled ? null : colors.line,
            dashed: !state.enabled,
            corners: corners,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight:
                    style.height ??
                    (mobile ? NamaaMobile.tab : NamaaDesktop.tab),
              ),
              child: Padding(
                padding:
                    style.padding ??
                    EdgeInsets.symmetric(
                      horizontal: mobile ? 20 : NamaaSpace.s3,
                      vertical: mobile ? 12 : 5,
                    ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: NamaaSpace.s2,
                  children: [
                    AnimatedDefaultTextStyle(
                      // A new theme shows its colors at once.
                      key: ValueKey(Theme.of(context).brightness),
                      duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
                      style: style
                          .words(
                            mobile ? NamaaText.label : NamaaText.labelSmall,
                          )
                          .copyWith(color: color),
                      child: Text(tab.label),
                    ),
                    if (tab.count > 0) NamaaCount(tab.count, inverse: selected),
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

class _Arrow extends StatelessWidget {
  const _Arrow({
    required this.back,
    required this.visible,
    required this.onTap,
  });

  final bool back;
  final bool visible;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    final strings = NamaaStrings.of(context);
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
        child: NamaaPressable(
          onTap: onTap,
          canFocus: false,
          label: back ? strings.previousTabs : strings.nextTabs,
          builder: (context, state) => NamaaSurface(
            color: state.pick(
              normal: colors.card,
              hover: colors.softHover,
              press: colors.softPress,
            ),
            child: SizedBox.square(
              dimension: NamaaDesktop.tab,
              child: Center(
                child: NamaaIcon(
                  back
                      ? PhosphorIconsLight.caretLeft
                      : PhosphorIconsLight.caretRight,
                  directional: true,
                  size: NamaaIconSize.xs,
                  color: colors.text,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The content of the chosen tab. It comes in from the side of its tab.
class NamaaTabContent extends StatefulWidget {
  const NamaaTabContent({
    super.key,
    required this.selected,
    required this.child,
  });

  final int selected;
  final Widget child;

  @override
  State<NamaaTabContent> createState() => _NamaaTabContentState();
}

class _NamaaTabContentState extends State<NamaaTabContent>
    with SingleTickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: NamaaMotion.baseEnter,
    value: 1,
  );
  double _from = 0;

  @override
  void didUpdateWidget(NamaaTabContent old) {
    super.didUpdateWidget(old);
    if (old.selected == widget.selected) return;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    _from = (widget.selected > old.selected) == rtl ? -20 : 20;
    if (!MediaQuery.disableAnimationsOf(context)) _enter.forward(from: 0);
  }

  @override
  void dispose() {
    _enter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _enter,
    child: KeyedSubtree(key: ValueKey(widget.selected), child: widget.child),
    builder: (context, child) {
      final t = NamaaMotion.easeEnter.transform(_enter.value);
      return Transform.translate(
        offset: Offset(_from * (1 - t), 0),
        child: Opacity(opacity: t, child: child),
      );
    },
  );
}

/// Tabs in a line with the black marker behind them, which is the first child.
/// Free width is shared equally.
class _TabLine extends MultiChildRenderObjectWidget {
  const _TabLine({
    required this.minWidth,
    required this.from,
    required this.to,
    required this.t,
    required this.direction,
    required super.children,
  });

  final double minWidth;
  final int from;
  final int to;
  final double t;
  final TextDirection direction;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderTabLine()..update(this);

  @override
  void updateRenderObject(BuildContext context, _RenderTabLine object) =>
      object.update(this);
}

class _TabData extends ContainerBoxParentData<RenderBox> {}

class _RenderTabLine extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _TabData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _TabData> {
  late _TabLine _line;

  void update(_TabLine line) {
    _line = line;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _TabData) child.parentData = _TabData();
  }

  @override
  void performLayout() {
    final tabs = getChildrenAsList().skip(1).toList();
    var width = 0.0;
    var height = 0.0;
    for (final tab in tabs) {
      tab.layout(const BoxConstraints(), parentUsesSize: true);
      width += tab.size.width;
      height = math.max(height, tab.size.height);
    }
    final extra = math.max(0, _line.minWidth - width) / tabs.length;
    final places = <Rect>[];
    final total = math.max(width, _line.minWidth);
    var x = 0.0;
    for (final tab in tabs) {
      final own = tab.size.width + extra;
      tab.layout(
        BoxConstraints.tightFor(width: own, height: height),
        parentUsesSize: true,
      );
      final left = _line.direction == TextDirection.rtl ? total - x - own : x;
      (tab.parentData! as _TabData).offset = Offset(left, 0);
      places.add(Offset(left, 0) & Size(own, height));
      x += own;
    }
    final marker = Rect.lerp(places[_line.from], places[_line.to], _line.t)!;
    firstChild!.layout(BoxConstraints.tight(marker.size));
    (firstChild!.parentData! as _TabData).offset = marker.topLeft;
    size = constraints.constrain(Size(total, height));
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
