import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/widgets/namaa_window.dart';

/// A page that is not inside the shell: one thing in the middle, and the bar
/// that moves and closes the window.
class PlainPage extends StatelessWidget {
  const PlainPage({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      children: [
        Center(child: child),
        const NamaaWindowBar(),
      ],
    ),
  );
}
