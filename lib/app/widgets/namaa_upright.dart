import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_device.dart';

/// Keeps a phone upright while a page that is drawn for it lives. A tablet
/// turns as it likes.
class NamaaUpright extends StatefulWidget {
  const NamaaUpright({super.key, required this.child});

  final Widget child;

  @override
  State<NamaaUpright> createState() => _NamaaUprightState();
}

class _NamaaUprightState extends State<NamaaUpright> {
  static const double _tablet = 600;

  /// The next page starts before the last one ends, so they are counted.
  static int _pages = 0;
  bool _holds = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_holds ||
        !NamaaDevice.isMobile(context) ||
        MediaQuery.sizeOf(context).shortestSide >= _tablet) {
      return;
    }
    _holds = true;
    if (_pages++ == 0) {
      unawaited(
        SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
      );
    }
  }

  @override
  void dispose() {
    if (_holds && --_pages == 0) {
      unawaited(SystemChrome.setPreferredOrientations([]));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
