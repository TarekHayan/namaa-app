import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/widgets/namaa_action_icon.dart';
import 'package:namaa/app/widgets/namaa_icon.dart';

/// Somewhere the user can go from anywhere in the app.
@immutable
class NamaaPlace {
  const NamaaPlace({
    required this.id,
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.motion,
    this.badge = 0,
  });

  final Object id;
  final String label;
  final IconData icon;

  /// The filled form of [icon].
  final IconData activeIcon;

  /// Shows what the place means at the moment it is chosen.
  final NamaaActionIcons? motion;

  /// How many new things wait there.
  final int badge;
}

/// Places that belong together in the sidebar of the desktop design.
@immutable
class NamaaPlaceGroup {
  const NamaaPlaceGroup({this.title, required this.places});

  final String? title;
  final List<NamaaPlace> places;
}

/// Something new that the user can add from anywhere in the app.
@immutable
class NamaaAddAction {
  const NamaaAddAction({
    required this.label,
    required this.icon,
    this.motion,
    required this.onAdd,
  });

  final String label;
  final IconData icon;
  final NamaaActionIcons? motion;
  final VoidCallback onAdd;
}

/// The icon of a place: light, and filled where the user is.
class NamaaPlaceIcon extends StatefulWidget {
  const NamaaPlaceIcon(
    this.place, {
    super.key,
    required this.active,
    required this.size,
    required this.color,
  });

  final NamaaPlace place;
  final bool active;
  final double size;
  final Color color;

  @override
  State<NamaaPlaceIcon> createState() => _NamaaPlaceIconState();
}

class _NamaaPlaceIconState extends State<NamaaPlaceIcon>
    with SingleTickerProviderStateMixin {
  /// Runs as long as the motion of the icon, which then turns filled.
  late final AnimationController _moving =
      AnimationController(vsync: this, value: 1)..addStatusListener((status) {
        if (status.isCompleted) setState(() {});
      });
  int _plays = 0;

  @override
  void didUpdateWidget(NamaaPlaceIcon old) {
    super.didUpdateWidget(old);
    final motion = widget.place.motion;
    if (widget.active &&
        !old.active &&
        motion != null &&
        !MediaQuery.disableAnimationsOf(context)) {
      _plays++;
      _moving
        ..duration = motion.duration
        ..forward(from: 0);
    }
  }

  @override
  void dispose() {
    _moving.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filled = widget.active && _moving.value == 1;
    final duration = NamaaMotion.of(context, NamaaMotion.fastEnter);
    final motion = widget.place.motion;
    return Stack(
      children: [
        AnimatedOpacity(
          opacity: filled ? 0 : 1,
          duration: duration,
          child: motion != null
              ? NamaaActionIcon(
                  motion,
                  play: _plays,
                  size: widget.size,
                  color: widget.color,
                )
              : NamaaIcon(
                  widget.place.icon,
                  size: widget.size,
                  color: widget.color,
                ),
        ),
        AnimatedOpacity(
          opacity: filled ? 1 : 0,
          duration: duration,
          child: NamaaIcon(
            widget.place.activeIcon,
            size: widget.size,
            color: widget.color,
          ),
        ),
      ],
    );
  }
}
