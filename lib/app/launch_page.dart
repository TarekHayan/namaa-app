import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/launch_screen.dart';
import 'package:namaa/app/widgets/namaa_glass.dart';
import 'package:namaa/app/widgets/namaa_window.dart';

/// The first place of the app: the mark grows, then [onDone] opens the app.
class LaunchPage extends StatelessWidget {
  const LaunchPage({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      const Positioned.fill(child: NamaaGlassWarmUp()),
      LaunchScreen(onDone: onDone),
      const Material(type: MaterialType.transparency, child: NamaaWindowBar()),
    ],
  );
}
