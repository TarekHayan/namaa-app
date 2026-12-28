import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_glass_tokens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_glass.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_place.dart';
import 'package:namaa/app/widgets/namaa_pressable.dart';
import 'package:namaa/app/widgets/namaa_scroll.dart';
import 'package:namaa/app/widgets/namaa_select.dart';
import 'package:namaa/app/widgets/namaa_sheet.dart';
import 'package:namaa/app/widgets/namaa_surface.dart';
import 'package:namaa/app/widgets/namaa_tag.dart';
import 'package:namaa/app/widgets/namaa_toast.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// Moves between places in the mobile design: a glass bar with their names,
/// and a plus that grows the bar into a panel.
///
/// It fills the screen above [child], because the panel covers it.
class NamaaDock extends StatefulWidget {
  const NamaaDock({
    super.key,
    required this.places,
    required this.current,
    required this.onPlace,
    required this.adds,
    this.hidden = false,
    this.style = const NamaaStyle(),
    required this.child,
  });

  /// The first four stay in the bar, the rest go to the panel.
  final List<NamaaPlace> places;
  final Object current;
  final ValueChanged<Object> onPlace;
  final List<NamaaAddAction> adds;

  /// Leaves its place to the bar of the page.
  final bool hidden;

  /// The bar, and the panel it grows into. Its accent is the plus and the place
  /// where the user is.
  final NamaaStyle style;
  final Widget child;

  static const int most = 4;

  @override
  State<NamaaDock> createState() => _NamaaDockState();
}

class _NamaaDockState extends State<NamaaDock> with TickerProviderStateMixin {
  late final AnimationController _grow = AnimationController(
    vsync: this,
    duration: NamaaMotion.morphEnter,
    reverseDuration: NamaaMotion.morphExit,
  )..addStatusListener(_onStatus);
  late final CurvedAnimation _size = CurvedAnimation(
    parent: _grow,
    curve: NamaaMotion.easeMorph,
    reverseCurve: NamaaMotion.easeMorph.flipped,
  );
  late final CurvedAnimation _glass = CurvedAnimation(
    parent: _grow,
    curve: const Interval(0, 0.75, curve: NamaaMotion.easeEnter),
  );

  /// The bar leaves in 180 ms, and comes back 120 ms after closing starts.
  late final CurvedAnimation _bar = CurvedAnimation(
    parent: _grow,
    curve: const Interval(0, 0.375, curve: NamaaMotion.easeEnter),
    reverseCurve: const Interval(1 / 6, 2 / 3),
  );
  late final CurvedAnimation _panel = CurvedAnimation(
    parent: _grow,
    curve: const Threshold(0),
    reverseCurve: const Interval(0.5, 1),
  );
  late final AnimationController _tiles = AnimationController(vsync: this);
  late final AnimationController _pull = AnimationController.unbounded(
    vsync: this,
  );
  bool _open = false;
  bool _passed = false;
  Object? _chosen;

  List<NamaaPlace> get _inBar =>
      widget.places.take(NamaaDock.most).toList(growable: false);
  List<NamaaPlace> get _more =>
      widget.places.skip(NamaaDock.most).toList(growable: false);

  void _onStatus(AnimationStatus status) {
    if (status.isDismissed) {
      _pull.value = 0;
      _tiles.value = 0;
    }
  }

  @override
  void dispose() {
    for (final curve in [_size, _glass, _bar, _panel]) {
      curve.dispose();
    }
    _grow.dispose();
    _tiles.dispose();
    _pull.dispose();
    super.dispose();
  }

  void _set(bool open) {
    if (open == _open) return;
    final still = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _open = open;
      _chosen = null;
    });
    NamaaToasts.maybeOf(context)?.hidden = open;
    if (still) {
      _grow.value = open ? 1 : 0;
      _tiles.value = open ? 1 : 0;
      return;
    }
    if (open) {
      _grow.forward();
      _tiles
        ..duration = _tileTime(widget.adds.length + _more.length)
        ..forward(from: 0);
    } else {
      _grow.reverse();
    }
  }

  static Duration _tileTime(int count) =>
      NamaaMotion.tileLead +
      NamaaMotion.tileStep * math.max(0, count - 1) +
      NamaaMotion.baseEnter;

  /// The icon moves first, then the panel closes.
  Future<void> _choose(
    Object id,
    VoidCallback run, {
    required bool now,
    required bool moves,
  }) async {
    if (_chosen != null) return;
    setState(() => _chosen = id);
    if (now) run();
    if (moves && !MediaQuery.disableAnimationsOf(context)) {
      await Future<void>.delayed(NamaaMotion.baseEnter);
    }
    if (!mounted) return;
    _set(false);
    if (now) return;
    // The panel leaves first, then what was asked for comes.
    if (!MediaQuery.disableAnimationsOf(context)) {
      await Future<void>.delayed(NamaaMotion.baseExit);
    }
    if (mounted) run();
  }

  void _drag(DragUpdateDetails details) {
    _pull.value = math.max(0, _pull.value + details.delta.dy);
    final passed = _pull.value > NamaaMobile.dragToClose;
    if (passed != _passed) {
      _passed = passed;
      NamaaHaptics.tick(context);
    }
  }

  void _drop(DragEndDetails _) {
    final closes = _pull.value > NamaaMobile.dragToClose;
    _passed = false;
    if (closes) {
      _set(false);
      return;
    }
    _pull.animateTo(
      0,
      duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
      curve: NamaaMotion.easeEnter,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    final bottom = namaaSystemBar(context) > 0
        ? NamaaMobile.dockBottomButtons
        : NamaaMobile.dockBottom;
    final room =
        MediaQuery.sizeOf(context).height -
        MediaQuery.viewPaddingOf(context).top -
        bottom -
        NamaaSpace.s3;
    return PopScope(
      canPop: !_open,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _set(false);
      },
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: (_, event) {
          if (!_open || event.logicalKey != LogicalKeyboardKey.escape) {
            return KeyEventResult.ignored;
          }
          _set(false);
          return KeyEventResult.handled;
        },
        child: Stack(
          children: [
            Positioned.fill(
              child: ExcludeSemantics(
                excluding: _open,
                child: ExcludeFocus(excluding: _open, child: widget.child),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                ignoring: !_open,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTap: () => _set(false),
                  child: FadeTransition(
                    opacity: _glass,
                    child: ColoredBox(color: colors.scrim),
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              start: NamaaSpace.s3,
              end: NamaaSpace.s3,
              bottom: bottom,
              child: _Leaving(
                gone: widget.hidden,
                child: Material(
                  type: MaterialType.transparency,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: NamaaSpace.s2,
                    children: [
                      Expanded(child: _growing(context, room)),
                      _plus(context),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _growing(BuildContext context, double room) => NamaaGlass(
    kind: NamaaGlassKind.bar,
    radius: NamaaRadius.md,
    style: widget.style,
    grown: _glass,
    child: AnimatedBuilder(
      animation: Listenable.merge([_size, _pull]),
      builder: (context, _) => _Growing(
        t: _size.value,
        pulled: _pull.value,
        maxHeight: math.min(560, room),
        children: [
          IgnorePointer(
            ignoring: _open,
            child: ExcludeSemantics(
              excluding: _open,
              child: ExcludeFocus(
                excluding: _open,
                child: AnimatedBuilder(
                  animation: _bar,
                  builder: (context, child) => Transform.translate(
                    offset: Offset(0, -16 * _bar.value),
                    child: Opacity(
                      opacity: 1 - _bar.value.clamp(0.0, 1.0),
                      child: child,
                    ),
                  ),
                  child: _barContent(context),
                ),
              ),
            ),
          ),
          Visibility(
            visible: _open || !_grow.isDismissed,
            maintainState: true,
            maintainAnimation: true,
            maintainSize: true,
            child: FadeTransition(
              opacity: _panel,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onVerticalDragUpdate: _open ? _drag : null,
                onVerticalDragEnd: _open ? _drop : null,
                child: _panelContent(context),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _barContent(BuildContext context) {
    final places = _inBar;
    final at = places.indexWhere((p) => p.id == widget.current);
    return Padding(
      padding: const EdgeInsets.all(NamaaSpace.s1),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedOpacity(
              opacity: at < 0 ? 0 : 1,
              duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
              child: AnimatedAlign(
                duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
                curve: NamaaMotion.easeEnter,
                alignment: AlignmentDirectional(
                  places.length < 2
                      ? 0
                      : -1 + 2 * math.max(0, at) / (places.length - 1),
                  0,
                ),
                child: FractionallySizedBox(
                  widthFactor: 1 / math.max(1, places.length),
                  heightFactor: 1,
                  child: NamaaLens(
                    corners: widget.style.corners == null
                        ? null
                        : widget.style
                              .innerCorners(
                                NamaaRadius.md,
                                NamaaSpace.s1,
                                Directionality.of(context),
                              )
                              .resolve(null),
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final place in places)
                Expanded(
                  child: _DockItem(
                    place: place,
                    active: place.id == widget.current,
                    style: widget.style,
                    onTap: () => widget.onPlace(place.id),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _panelContent(BuildContext context) {
    final strings = NamaaStrings.of(context);
    final more = _more;
    final count = widget.adds.length + more.length;
    return NamaaScroll(
      padding: const EdgeInsets.all(NamaaSpace.s2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.adds.isNotEmpty) ...[
            _PanelTitle(strings.add),
            _TileGrid(
              tiles: [
                for (final (i, add) in widget.adds.indexed)
                  _rising(
                    count - 1 - i,
                    count,
                    _PanelTile(
                      label: add.label,
                      icon: add.icon,
                      motion: add.motion,
                      style: widget.style,
                      playing: _chosen == add,
                      onTap: () => _choose(
                        add,
                        add.onAdd,
                        now: false,
                        moves: add.motion != null,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (more.isNotEmpty) ...[
            if (widget.adds.isNotEmpty) const SizedBox(height: NamaaSpace.s3),
            _PanelTitle(strings.morePlaces),
            _TileGrid(
              tiles: [
                for (final (i, place) in more.indexed)
                  _rising(
                    more.length - 1 - i,
                    count,
                    _PanelTile(
                      label: place.label,
                      icon: place.icon,
                      motion: place.motion,
                      badge: place.badge,
                      style: widget.style,
                      active: place.id == widget.current,
                      playing: _chosen == place.id,
                      onTap: () => _choose(
                        place.id,
                        () => widget.onPlace(place.id),
                        now: true,
                        moves: place.motion != null,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// A tile comes up from below. The lowest one is first.
  Widget _rising(int order, int count, Widget tile) {
    final total = _tileTime(count).inMilliseconds;
    final start =
        (NamaaMotion.tileLead + NamaaMotion.tileStep * order).inMilliseconds /
        total;
    final end = start + NamaaMotion.baseEnter.inMilliseconds / total;
    return AnimatedBuilder(
      animation: _tiles,
      child: tile,
      builder: (context, child) {
        final t = Interval(
          start,
          math.min(1, end),
          curve: NamaaMotion.easeEnter,
        ).transform(_tiles.value);
        return Transform.translate(
          offset: Offset(0, 12 * (1 - t)),
          child: Opacity(opacity: t.clamp(0.0, 1.0), child: child),
        );
      },
    );
  }

  Widget _plus(BuildContext context) {
    final style = widget.style;
    final colors = style.holding(NamaaColors.of(context));
    final strings = NamaaStrings.of(context);
    final tokens = NamaaGlassTokens.of(colors);
    final inPanel = _more.any((p) => p.id == widget.current);
    return NamaaPressable(
      onTap: () => _set(!_open),
      label: _open ? strings.close : strings.add,
      corners: style.corners,
      builder: (context, state) => SizedBox.square(
        dimension: NamaaMobile.dock,
        child: AnimatedBuilder(
          animation: _grow,
          builder: (context, _) {
            final t = _glass.value.clamp(0.0, 1.0);
            final color = Color.lerp(colors.onPrimary, colors.text, t)!;
            return Stack(
              fit: StackFit.expand,
              children: [
                NamaaGlass(
                  kind: NamaaGlassKind.bar,
                  radius: NamaaMobile.dock / 2,
                  style: style,
                  reveal: _glass,
                  child: const SizedBox.expand(),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: style.cornersOr(NamaaMobile.dock / 2),
                    color:
                        (state.pressed ? colors.primaryPress : colors.primary)
                            .withValues(alpha: 1 - t),
                    boxShadow: [
                      BoxShadow(
                        color: tokens.shadow.color.withValues(
                          alpha: tokens.shadow.color.a * (1 - t),
                        ),
                        offset: tokens.shadow.offset,
                        blurRadius: tokens.shadow.blurRadius,
                      ),
                    ],
                  ),
                ),
                Center(
                  child: Transform.rotate(
                    angle: _size.value * 135 * math.pi / 180,
                    child: NamaaIcon(
                      PhosphorIconsLight.plus,
                      size: style.iconSize,
                      color: color,
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AnimatedScale(
                      scale: inPanel && !_open ? 1 : 0,
                      duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
                      curve: NamaaMotion.easeEnter,
                      child: SizedBox.square(
                        dimension: 6,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: color,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Fades and falls a little, and does nothing while it is [gone].
class _Leaving extends StatelessWidget {
  const _Leaving({required this.gone, required this.child});

  final bool gone;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: gone,
    child: ExcludeSemantics(
      excluding: gone,
      child: ExcludeFocus(
        excluding: gone,
        child: AnimatedSlide(
          offset: Offset(0, gone ? 20 / NamaaMobile.dock : 0),
          duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
          curve: NamaaMotion.easeEnter,
          child: AnimatedOpacity(
            opacity: gone ? 0 : 1,
            duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
            child: child,
          ),
        ),
      ),
    ),
  );
}

class _DockItem extends StatelessWidget {
  const _DockItem({
    required this.place,
    required this.active,
    required this.style,
    required this.onTap,
  });

  final NamaaPlace place;
  final bool active;
  final NamaaStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    final color = active || !colors.isDark ? colors.text : colors.text2;
    return NamaaPressable(
      onTap: onTap,
      selected: active,
      scale: 1,
      ringGap: -NamaaLine.focus,
      minTouch: false,
      builder: (context, state) => ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: NamaaMobile.dock - NamaaSpace.s2,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 2,
            children: [
              AnimatedScale(
                scale: state.pressed ? NamaaPress.small : 1,
                duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
                curve: NamaaMotion.easeEnter,
                child: NamaaBadge(
                  count: place.badge,
                  behind: colors.bg.withValues(alpha: 0),
                  child: NamaaPlaceIcon(
                    place,
                    active: active,
                    size: style.iconSize ?? NamaaIconSize.md,
                    color: active ? colors.primaryEdge : color,
                  ),
                ),
              ),
              MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.33,
                child: Text(
                  place.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style.words(NamaaText.caption).copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PanelTitle extends StatelessWidget {
  const _PanelTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 4, 12, 4 + NamaaSpace.s2),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: NamaaText.caption.copyWith(color: NamaaColors.of(context).text2),
      ),
    ),
  );
}

/// Every row is full: three tiles, or two where three would leave a gap.
class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.tiles});

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) {
    final big = MediaQuery.textScalerOf(context).scale(10) > 13;
    final rows = big
        ? [
            for (var i = 0; i < tiles.length; i += 2)
              math.min(2, tiles.length - i),
          ]
        : namaaTileRows(tiles.length);
    var start = 0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: NamaaSpace.s2,
      children: [
        for (final count in rows)
          Row(
            spacing: NamaaSpace.s2,
            children: [
              for (final tile in tiles.sublist(start, start += count))
                Expanded(child: tile),
            ],
          ),
      ],
    );
  }
}

class _PanelTile extends StatelessWidget {
  const _PanelTile({
    required this.label,
    required this.icon,
    required this.motion,
    required this.playing,
    required this.onTap,
    required this.style,
    this.active = false,
    this.badge = 0,
  });

  final String label;
  final IconData icon;
  final NamaaActionIcons? motion;
  final bool playing;
  final bool active;
  final int badge;
  final NamaaStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    final color = active ? colors.onPrimary : colors.text;
    return NamaaPressable(
      onTap: onTap,
      selected: active,
      radius: NamaaRadius.row,
      ringGap: -NamaaLine.focus,
      builder: (context, state) => NamaaSurface(
        color: active
            ? colors.primary
            : state.pressed
            ? colors.softPress
            : colors.fill,
        corners: BorderRadius.circular(NamaaRadius.row),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: NamaaMobile.tile,
            minWidth: double.infinity,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: NamaaSpace.s1,
              vertical: NamaaSpace.s2,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: NamaaSpace.s1,
              children: [
                NamaaBadge(
                  count: badge,
                  behind: colors.bg.withValues(alpha: 0),
                  child: motion != null
                      ? NamaaActionIcon(
                          motion!,
                          play: playing,
                          size: NamaaIconSize.tile,
                          color: color,
                        )
                      : NamaaIcon(icon, size: NamaaIconSize.tile, color: color),
                ),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: style
                      .words(NamaaText.labelSmall)
                      .copyWith(color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Holds the bar and the panel at the same bottom edge. Its height goes from
/// the first to the second.
class _Growing extends MultiChildRenderObjectWidget {
  const _Growing({
    required this.t,
    required this.pulled,
    required this.maxHeight,
    required super.children,
  });

  final double t;
  final double pulled;
  final double maxHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderGrowing(t, pulled, maxHeight);

  @override
  void updateRenderObject(BuildContext context, _RenderGrowing object) =>
      object.update(t, pulled, maxHeight);
}

class _GrowingData extends ContainerBoxParentData<RenderBox> {}

class _RenderGrowing extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _GrowingData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _GrowingData> {
  _RenderGrowing(this._t, this._pulled, this._maxHeight);

  double _t;
  double _pulled;
  double _maxHeight;

  void update(double t, double pulled, double maxHeight) {
    if (t == _t && pulled == _pulled && maxHeight == _maxHeight) return;
    _t = t;
    _pulled = pulled;
    _maxHeight = maxHeight;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _GrowingData) child.parentData = _GrowingData();
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final bar = firstChild!;
    final panel = lastChild!;
    bar.layout(BoxConstraints.tightFor(width: width), parentUsesSize: true);
    panel.layout(
      BoxConstraints(minWidth: width, maxWidth: width, maxHeight: _maxHeight),
      parentUsesSize: true,
    );
    final open = math.max(bar.size.height, panel.size.height - _pulled);
    final height = bar.size.height + (open - bar.size.height) * _t;
    size = constraints.constrain(Size(width, height));
    for (final child in [bar, panel]) {
      (child.parentData! as _GrowingData).offset = Offset(
        0,
        size.height - child.size.height,
      );
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
