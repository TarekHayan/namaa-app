import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const MethodChannel appIconChannel = MethodChannel('namaa/app_icon');

/// The colors of the app icon that the user can choose.
enum AppIconColor {
  original,
  green,
  blue,
  turquoise,
  sunset,
  burgundy,
  sand;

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
