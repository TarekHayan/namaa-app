import 'package:material_ui/material_ui.dart';

/// Draws a Phosphor icon as designed in both languages.
///
/// The package mirrors every icon in Arabic, which turns a check mark
/// backwards. Set [directional] only for icons that point along the reading
/// direction, such as back and next arrows.
class NamaaIcon extends StatelessWidget {
  const NamaaIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
    this.directional = false,
  });

  final IconData icon;
  final double? size;
  final Color? color;
  final String? semanticLabel;
  final bool directional;

  @override
  Widget build(BuildContext context) => Icon(
    icon,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
    textDirection: directional ? null : TextDirection.ltr,
  );
}
