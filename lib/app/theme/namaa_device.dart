import 'package:material_ui/material_ui.dart';

/// The two separate designs. The platform picks one, never the window width.
enum NamaaDevice {
  mobile,
  desktop;

  static NamaaDevice of(BuildContext context) =>
      switch (Theme.of(context).platform) {
        TargetPlatform.android ||
        TargetPlatform.iOS ||
        TargetPlatform.fuchsia => mobile,
        TargetPlatform.linux ||
        TargetPlatform.macOS ||
        TargetPlatform.windows => desktop,
      };

  static bool isMobile(BuildContext context) => of(context) == mobile;
}
