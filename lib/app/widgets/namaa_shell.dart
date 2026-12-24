import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_device.dart';
import 'package:namaa/app/widgets/namaa_dock.dart';
import 'package:namaa/app/widgets/namaa_place.dart';
import 'package:namaa/app/widgets/namaa_sidebar.dart';

/// The frame around every page: the dock on mobile, the sidebar on desktop.
class NamaaShell extends StatefulWidget {
  const NamaaShell({
    super.key,
    required this.groups,
    this.last,
    required this.current,
    required this.onPlace,
    this.adds = const [],
    this.hidesDock = false,
    required this.child,
  });

  /// The first four places of all groups are in the dock on mobile.
  final List<NamaaPlaceGroup> groups;

  /// The place that is apart from the others, such as the settings.
  final NamaaPlace? last;
  final Object current;
  final ValueChanged<Object> onPlace;
  final List<NamaaAddAction> adds;

  /// For a page with its own bar at the bottom on mobile.
  final bool hidesDock;
  final Widget child;

  /// Tells pages that the user pressed the place where they are, to go back to
  /// the top.
  static Listenable? samePlaceOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SamePlace>()?.pressed;

  @override
  State<NamaaShell> createState() => _NamaaShellState();
}

class _NamaaShellState extends State<NamaaShell> {
  final _Pressed _same = _Pressed();

  @override
  void dispose() {
    _same.dispose();
    super.dispose();
  }

  void _onPlace(Object id) =>
      id == widget.current ? _same.press() : widget.onPlace(id);

  @override
  Widget build(BuildContext context) {
    final page = _SamePlace(pressed: _same, child: widget.child);
    if (NamaaDevice.isMobile(context)) {
      return NamaaDock(
        places: [
          for (final group in widget.groups) ...group.places,
          ?widget.last,
        ],
        hidden: widget.hidesDock,
        current: widget.current,
        onPlace: _onPlace,
        adds: widget.adds,
        child: page,
      );
    }
    return ColoredBox(
      color: NamaaColors.of(context).bg,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NamaaSidebar(
            groups: widget.groups,
            last: widget.last,
            current: widget.current,
            onPlace: _onPlace,
            adds: widget.adds,
          ),
          Expanded(child: page),
        ],
      ),
    );
  }
}

class _Pressed extends ChangeNotifier {
  void press() => notifyListeners();
}

class _SamePlace extends InheritedWidget {
  const _SamePlace({required this.pressed, required super.child});

  final Listenable pressed;

  @override
  bool updateShouldNotify(_SamePlace old) => old.pressed != pressed;
}
