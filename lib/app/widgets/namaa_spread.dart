import 'package:material_ui/material_ui.dart';

/// Shows [child] in a circle that grows from [from] until it fills the page.
class NamaaSpread extends StatelessWidget {
  const NamaaSpread({
    super.key,
    required this.from,
    required this.shown,
    required this.child,
  });

  /// In the coordinates of the page.
  final Offset from;
  final Animation<double> shown;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: shown,
    child: child,
    builder: (context, child) => ClipPath(
      clipBehavior: shown.isCompleted ? Clip.none : Clip.antiAlias,
      clipper: _Circle(from, shown.value),
      child: child,
    ),
  );
}

class _Circle extends CustomClipper<Path> {
  const _Circle(this.from, this.shown);

  final Offset from;
  final double shown;

  @override
  Path getClip(Size size) {
    final far = [
      Offset.zero,
      size.topRight(Offset.zero),
      size.bottomLeft(Offset.zero),
      size.bottomRight(Offset.zero),
    ].map((corner) => (corner - from).distance).reduce((a, b) => a > b ? a : b);
    return Path()
      ..addOval(Rect.fromCircle(center: from, radius: (far + 2) * shown));
  }

  @override
  bool shouldReclip(_Circle old) => old.shown != shown || old.from != from;
}
