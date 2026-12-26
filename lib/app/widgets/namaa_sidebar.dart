import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_style.dart';
import 'package:namaa/app/theme/namaa_text.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_command_menu.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';
import 'package:namaa/app/widgets/namaa_place.dart';
import 'package:namaa/app/widgets/namaa_pressable.dart';
import 'package:namaa/app/widgets/namaa_scroll.dart';
import 'package:namaa/app/widgets/namaa_shortcut.dart';
import 'package:namaa/app/widgets/namaa_surface.dart';
import 'package:namaa/app/widgets/namaa_tag.dart';
import 'package:namaa/app/widgets/namaa_tip.dart';
import 'package:namaa/app/widgets/namaa_window.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// Moves between places in the desktop design. It folds to icons by itself in
/// a narrow window, and the user can open it again. A wide window goes back to
/// what the user chose there.
class NamaaSidebar extends StatefulWidget {
  const NamaaSidebar({
    super.key,
    required this.groups,
    this.last,
    required this.current,
    required this.onPlace,
    required this.adds,
    this.folded = false,
    this.onFolded,
    this.style = const NamaaStyle(),
  });

  final List<NamaaPlaceGroup> groups;

  /// What the user chose for a wide window.
  final bool folded;

  /// Hears a new choice. Folding by itself, and opening in a narrow window,
  /// are not choices.
  final ValueChanged<bool>? onFolded;

  /// Alone at the bottom, such as the settings.
  final NamaaPlace? last;
  final Object current;
  final ValueChanged<Object> onPlace;
  final List<NamaaAddAction> adds;

  /// Its pieces: the name above them keeps the colors of the page. Its accent
  /// is the place where the user is, its height and text are those of each
  /// place, and its width is the one it opens to.
  final NamaaStyle style;

  static const foldShortcut = NamaaShortcut(LogicalKeyboardKey.keyB);

  @override
  State<NamaaSidebar> createState() => _NamaaSidebarState();
}

class _NamaaSidebarState extends State<NamaaSidebar> {
  final Map<Object, FocusNode> _nodes = {};
  bool? _narrow;
  late bool _chosen = widget.folded;
  late bool _folded;

  List<NamaaPlace> get _places => [
    for (final group in widget.groups) ...group.places,
    ?widget.last,
  ];

  FocusNode _node(Object id) => _nodes[id] ??= FocusNode();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final narrow =
        MediaQuery.sizeOf(context).width < NamaaDesktop.sidebarFoldsBelow;
    if (narrow != _narrow) {
      _narrow = narrow;
      _folded = narrow || _chosen;
    }
  }

  @override
  void didUpdateWidget(NamaaSidebar old) {
    super.didUpdateWidget(old);
    if (widget.folded == old.folded) return;
    _chosen = widget.folded;
    if (!_narrow!) _folded = _chosen;
  }

  @override
  void dispose() {
    for (final node in _nodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  void _toggle() {
    setState(() => _folded = !_folded);
    if (_narrow!) return;
    _chosen = _folded;
    widget.onFolded?.call(_folded);
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final places = _places;
    final at = places.indexWhere((p) => _nodes[p.id]?.hasFocus ?? false);
    if (at < 0) return KeyEventResult.ignored;
    final to = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowDown => at + 1,
      LogicalKeyboardKey.arrowUp => at - 1,
      LogicalKeyboardKey.home => 0,
      LogicalKeyboardKey.end => places.length - 1,
      _ => null,
    };
    if (to == null) return KeyEventResult.ignored;
    _node(places[to % places.length].id).requestFocus();
    return KeyEventResult.handled;
  }

  double get _width => widget.style.width ?? NamaaDesktop.sidebar;

  @override
  Widget build(BuildContext context) {
    final last = widget.last;
    final style = widget.style;
    final colors = style.filled(NamaaColors.of(context));
    Widget piece(Widget child) => NamaaColorScope.part(
      context,
      colors: colors,
      child: _Piece(style: style, child: child),
    );
    return NamaaShortcutListener(
      shortcut: NamaaSidebar.foldShortcut,
      onInvoke: _toggle,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: _onKey,
        child: Padding(
          padding: const EdgeInsets.all(NamaaSpace.s2),
          child: AnimatedContainer(
            duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
            curve: NamaaMotion.easeEnter,
            width: _folded ? NamaaDesktop.sidebarFolded : _width,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: NamaaSpace.s2,
              children: [
                _Head(folded: _folded, onToggle: _toggle),
                if (widget.adds.isNotEmpty)
                  NamaaColorScope.part(
                    context,
                    colors: colors,
                    child: _AddButton(
                      folded: _folded,
                      adds: widget.adds,
                      style: style,
                      width: _width,
                    ),
                  ),
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: piece(
                      NamaaScroll(
                        padding: const EdgeInsets.all(NamaaSpace.s2),
                        child: _placeList(context, colors),
                      ),
                    ),
                  ),
                ),
                if (last != null)
                  piece(
                    Padding(
                      padding: const EdgeInsets.all(NamaaSpace.s2),
                      child: _item(last, ownMarker: true),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(NamaaPlace place, {bool ownMarker = false}) => _SideItem(
    key: ValueKey(place.id),
    place: place,
    active: place.id == widget.current,
    folded: _folded,
    ownMarker: ownMarker,
    focusNode: _node(place.id),
    style: widget.style,
    width: _width,
    onTap: () => widget.onPlace(place.id),
  );

  /// The heights are known, so the black marker can slide between the places.
  Widget _placeList(BuildContext context, NamaaColors colors) {
    final scaler = MediaQuery.textScalerOf(context);
    final words = widget.style.words(NamaaText.small);
    final row = math.max(
      widget.style.height ?? NamaaDesktop.sidebarRow,
      scaler.scale(words.fontSize!) * words.height! + NamaaSpace.s2 * 2,
    );
    final title =
        scaler.scale(NamaaText.caption.fontSize!) * NamaaText.caption.height! +
        NamaaSpace.s1 * 2;
    final children = <Widget>[];
    double? marker;
    var y = 0.0;
    for (final (g, group) in widget.groups.indexed) {
      if (g > 0 || group.title != null) {
        final gap = g > 0 ? NamaaSpace.s3 : 0.0;
        children.add(
          Padding(
            padding: EdgeInsets.only(top: gap),
            child: _GroupTitle(group.title, height: title, folded: _folded),
          ),
        );
        y += gap + title;
      }
      for (final (i, place) in group.places.indexed) {
        if (i > 0) {
          children.add(const SizedBox(height: 2));
          y += 2;
        }
        if (place.id == widget.current) marker = y;
        children.add(SizedBox(height: row, child: _item(place)));
        y += row;
      }
    }
    return Stack(
      children: [
        AnimatedPositioned(
          duration: NamaaMotion.of(context, NamaaMotion.baseEnter),
          curve: NamaaMotion.easeEnter,
          top: marker ?? 0,
          left: 0,
          right: 0,
          height: row,
          child: AnimatedOpacity(
            opacity: marker == null ? 0 : 1,
            duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: _rowCorners(context, widget.style),
              ),
            ),
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ],
    );
  }
}

/// The corners of a place, which is inside a piece.
BorderRadiusGeometry _rowCorners(BuildContext context, NamaaStyle style) =>
    style.innerCorners(
      NamaaRadius.row,
      NamaaSpace.s2,
      Directionality.of(context),
    );

class _Piece extends StatelessWidget {
  const _Piece({required this.style, required this.child});

  final NamaaStyle style;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: NamaaColors.of(context).fill,
      borderRadius: style.cornersOr(NamaaRadius.md),
      border: style.line == null
          ? null
          : Border.all(
              color: style.line!,
              width: style.lineWidth ?? NamaaLine.border,
            ),
    ),
    child: child,
  );
}

/// The name of the app and the button that folds the sidebar. It moves the
/// window too.
class _Head extends StatelessWidget {
  const _Head({required this.folded, required this.onToggle});

  final bool folded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final strings = NamaaStrings.of(context);
    final duration = NamaaMotion.of(context, NamaaMotion.baseEnter);
    // The three buttons of a Mac take the place of the name.
    final mac = NamaaWindow.isMac(context);
    final above = folded && NamaaWindow.macButtonsAtStart(context);
    return SizedBox(
      height: NamaaDesktop.round + NamaaSpace.s2 + (above ? 28 : 0),
      child: Stack(
        children: [
          const Positioned.fill(child: NamaaWindowDragArea()),
          if (!mac)
            PositionedDirectional(
              start: 12,
              top: 0,
              bottom: 0,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: folded ? 0 : 1,
                  duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
                  child: Center(
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 1.5,
                      child: Text(
                        strings.appName,
                        style: NamaaText.label.copyWith(
                          color: NamaaColors.of(context).text,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          AnimatedAlign(
            duration: duration,
            curve: NamaaMotion.easeEnter,
            alignment: above
                ? Alignment.bottomCenter
                : folded
                ? Alignment.center
                : AlignmentDirectional.centerEnd,
            child: NamaaIconButton(
              icon: const NamaaIcon(
                PhosphorIconsLight.sidebarSimple,
                directional: true,
              ),
              label: folded ? strings.openSidebar : strings.foldSidebar,
              kind: NamaaButtonKind.text,
              shortcut: NamaaSidebar.foldShortcut,
              runsShortcut: false,
              tipBeside: true,
              onPressed: onToggle,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({
    required this.folded,
    required this.adds,
    required this.style,
    required this.width,
  });

  final bool folded;
  final List<NamaaAddAction> adds;
  final NamaaStyle style;
  final double width;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    final label = NamaaStrings.of(context).add;
    return Builder(
      builder: (context) => NamaaPressable(
        label: label,
        corners: style.corners,
        onTap: () => adds.length == 1
            ? adds.single.onAdd()
            : openNamaaMenu(context, [
                for (final add in adds)
                  NamaaCommand(
                    label: add.label,
                    icon: add.icon,
                    motion: add.motion,
                    onRun: add.onAdd,
                  ),
              ], keyboard: NamaaKeyboardMode.active.value),
        builder: (context, state) => NamaaTip(
          text: label,
          beside: true,
          visible: folded && (state.hovered || state.ringed),
          child: NamaaSurface(
            color: state.pick(
              normal: colors.fill,
              hover: colors.softHover,
              press: colors.softPress,
            ),
            line: style.line,
            lineWidth: style.lineWidth ?? NamaaLine.border,
            corners: style.cornersOr(NamaaRadius.md),
            child: _SideLine(
              icon: NamaaActionIcon(
                NamaaActionIcons.plus,
                size: style.iconSize ?? NamaaIconSize.sm,
                color: colors.text,
              ),
              iconSize: style.iconSize ?? NamaaIconSize.sm,
              minHeight: style.height ?? NamaaDesktop.sidebarRow,
              side: 22,
              width: width,
              label: label,
              folded: folded,
              style: style
                  .words(NamaaText.labelSmall)
                  .copyWith(color: colors.text),
            ),
          ),
        ),
      ),
    );
  }
}

/// An icon and its name. The icon stays in its place while the name goes.
class _SideLine extends StatelessWidget {
  const _SideLine({
    required this.icon,
    required this.iconSize,
    required this.minHeight,
    required this.side,
    required this.width,
    required this.label,
    required this.folded,
    required this.style,
    this.end,
  });

  final Widget icon;
  final double iconSize;
  final double minHeight;
  final double side;

  /// The whole width when the sidebar is open. The words keep it while the
  /// sidebar folds, so they never wrap or move.
  final double width;
  final String label;
  final bool folded;
  final TextStyle style;
  final Widget? end;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: minHeight),
    child: Row(
      children: [
        SizedBox(width: side),
        icon,
        Expanded(
          child: ClipRect(
            child: OverflowBox(
              fit: OverflowBoxFit.deferToChild,
              alignment: AlignmentDirectional.centerStart,
              minWidth: width - side - iconSize,
              maxWidth: width - side - iconSize,
              child: AnimatedOpacity(
                opacity: folded ? 0 : 1,
                duration: NamaaMotion.of(context, NamaaMotion.fastEnter),
                child: Padding(
                  padding: EdgeInsetsDirectional.only(start: 12, end: side),
                  child: Row(
                    spacing: NamaaSpace.s2,
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.fade,
                          style: style,
                        ),
                      ),
                      ?end,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _SideItem extends StatelessWidget {
  const _SideItem({
    super.key,
    required this.place,
    required this.active,
    required this.folded,
    required this.ownMarker,
    required this.focusNode,
    required this.style,
    required this.width,
    required this.onTap,
  });

  final NamaaPlace place;
  final bool active;
  final bool folded;

  /// Draws the black surface itself, because no marker slides behind it.
  final bool ownMarker;
  final FocusNode focusNode;
  final NamaaStyle style;

  /// Of the whole sidebar.
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    final color = active ? colors.onPrimary : colors.text;
    final corners = _rowCorners(context, style);
    final iconSize = style.iconSize ?? NamaaIconSize.sm;
    return NamaaPressable(
      onTap: onTap,
      selected: active,
      label: place.label,
      focusNode: focusNode,
      scale: 1,
      radius: NamaaRadius.row,
      corners: style.corners == null ? null : corners,
      ringGap: active ? -NamaaLine.focus * 2 : -NamaaLine.focus,
      ringColor: color,
      builder: (context, state) => NamaaTip(
        text: place.label,
        beside: true,
        visible: folded && (state.hovered || state.ringed),
        child: NamaaSurface(
          color: active
              ? colors.primary.withValues(alpha: ownMarker ? 1 : 0)
              : state.pick(
                  normal: colors.softHover.withValues(alpha: 0),
                  hover: colors.softHover,
                  press: colors.softPress,
                ),
          corners: corners,
          child: _SideLine(
            icon: NamaaBadge(
              // The number would cover an icon this small.
              dot: true,
              count: folded ? place.badge : 0,
              behind: active ? colors.primary : colors.fill,
              child: NamaaPlaceIcon(
                place,
                active: active,
                size: iconSize,
                color: color,
              ),
            ),
            iconSize: iconSize,
            minHeight: style.height ?? NamaaDesktop.sidebarRow,
            side: 14,
            width: width - NamaaSpace.s2 * 2,
            label: place.label,
            folded: folded,
            style: style.words(NamaaText.small).copyWith(color: color),
            end: place.badge == 0
                ? null
                : NamaaCount(place.badge, inverse: active),
          ),
        ),
      ),
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text, {required this.height, required this.folded});

  final String? text;
  final double height;
  final bool folded;

  @override
  Widget build(BuildContext context) {
    final colors = NamaaColors.of(context);
    final duration = NamaaMotion.of(context, NamaaMotion.fastEnter);
    final asLine = folded || text == null;
    return SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Stack(
          alignment: AlignmentDirectional.centerStart,
          children: [
            AnimatedOpacity(
              opacity: asLine ? 1 : 0,
              duration: duration,
              child: ColoredBox(
                color: colors.line,
                child: const SizedBox(
                  height: NamaaLine.border,
                  width: double.infinity,
                ),
              ),
            ),
            if (text != null)
              AnimatedOpacity(
                opacity: folded ? 0 : 1,
                duration: duration,
                child: Semantics(
                  header: true,
                  child: Text(
                    text!,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.clip,
                    style: NamaaText.caption.copyWith(color: colors.text2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
