import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/identity_tokens.dart';
import 'package:namaa/app/widgets/namaa_loader.dart';

/// Grows the Namaa mark once, rests on it, then calls [onDone].
class LaunchScreen extends StatefulWidget {
  const LaunchScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<LaunchScreen> createState() => _LaunchScreenState();
}

class _LaunchScreenState extends State<LaunchScreen> {
  late final Timer _lead;
  Timer? _rest;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _lead = Timer(
      IdentityMotion.launchLead,
      () => setState(() => _started = true),
    );
  }

  @override
  void dispose() {
    _lead.cancel();
    _rest?.cancel();
    super.dispose();
  }

  void _grown() => _rest = Timer(IdentityMotion.launchRest, widget.onDone);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: IdentityColors.of(context).background,
      body: Center(
        child: _started
            ? NamaaLoader(mode: NamaaLoaderMode.once, onCompleted: _grown)
            : null,
      ),
    );
  }
}
