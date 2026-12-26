import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/foundation/settings/app_icon_color.dart';

export 'package:namaa/foundation/settings/app_icon_color.dart';

const MethodChannel appIconChannel = MethodChannel('namaa/app_icon');

extension AppIconImages on AppIconColor {
  String image({required bool dark}) => '${_asset(dark)}.png';

  String windowIcon({required bool dark}) => '${_asset(dark)}.ico';

  String _asset(bool dark) =>
      'assets/app_icons/${name}_${dark ? 'dark' : 'light'}';
}

/// Phones keep the chosen icon and pick light or dark by themselves. Computers
/// show it only while the app is open, in the mode it is given.
bool get iconBelongsToDevice =>
    defaultTargetPlatform == TargetPlatform.iOS ||
    defaultTargetPlatform == TargetPlatform.android;

Future<AppIconColor> currentAppIcon() async {
  if (!iconBelongsToDevice) return AppIconColor.original;
  final name = await _call<String>('get');
  return AppIconColor.values.asNameMap()[name] ?? AppIconColor.original;
}

Future<void> setAppIcon(AppIconColor icon, {required bool dark}) async {
  final Object argument;
  switch (defaultTargetPlatform) {
    case TargetPlatform.iOS || TargetPlatform.android:
      argument = icon.name;
    case TargetPlatform.windows:
      argument = icon.windowIcon(dark: dark);
    case TargetPlatform.macOS:
      final data = await rootBundle.load(icon.image(dark: dark));
      argument = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
    case TargetPlatform.linux || TargetPlatform.fuchsia:
      return;
  }
  await _call<void>('set', argument);
}

Future<T?> _call<T>(String method, [Object? argument]) async {
  try {
    return await appIconChannel.invokeMethod<T>(method, argument);
  } on PlatformException catch (e) {
    debugPrint('App icon $method failed: ${e.message}');
  } on MissingPluginException {
    debugPrint('App icon channel is missing');
  }
  return null;
}

/// Shows the icon that the user chose around the app.
///
/// A phone keeps the icon by itself, and an iPhone tells the user about every
/// change, so a phone hears only of a real change. A computer forgets it when
/// the app closes.
class AppIconKeeper extends StatefulWidget {
  const AppIconKeeper({super.key, required this.icon, required this.child});

  final AppIconColor icon;
  final Widget child;

  @override
  State<AppIconKeeper> createState() => _AppIconKeeperState();
}

class _AppIconKeeperState extends State<AppIconKeeper> {
  late (AppIconColor, bool)? _shown = iconBelongsToDevice
      ? (widget.icon, false)
      : null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _show();
  }

  @override
  void didUpdateWidget(AppIconKeeper old) {
    super.didUpdateWidget(old);
    _show();
  }

  void _show() {
    final dark =
        Theme.of(context).brightness == Brightness.dark && !iconBelongsToDevice;
    final icon = (widget.icon, dark);
    if (icon == _shown) return;
    _shown = icon;
    unawaited(setAppIcon(widget.icon, dark: dark));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
