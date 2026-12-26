import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/widgets/namaa_window.dart';

/// Stands where the first designed screens will be.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Stack(
      children: [
        Center(child: Text('Namaa')),
        NamaaWindowBar(),
      ],
    ),
  );
}
