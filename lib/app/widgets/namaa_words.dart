import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';

/// The words and icons of a page, a shell or a window that have no color of
/// their own. They change at once with the theme.
///
/// The [Scaffold] below them fades the color for 200 ms, and every word that is
/// on the screen is built and drawn again in each frame of it.
class NamaaWords extends StatelessWidget {
  const NamaaWords({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final color = NamaaColors.of(context).text;
    return DefaultTextStyle(
      style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: color),
      child: IconTheme.merge(
        data: IconThemeData(color: color),
        child: child,
      ),
    );
  }
}
