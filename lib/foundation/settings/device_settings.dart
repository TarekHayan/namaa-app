import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:namaa/foundation/settings/app_icon_color.dart';

part 'device_settings.freezed.dart';

/// What belongs to this device alone, and what the app has to know before its
/// first frame.
@freezed
abstract class DeviceSettings with _$DeviceSettings {
  const factory DeviceSettings({
    @Default(ThemeMode.system) ThemeMode theme,
    @Default(AppIconColor.original) AppIconColor icon,
    @Default(true) bool haptics,
    @Default(false) bool solidGlass,

    /// As the user left the side bar in a wide window.
    @Default(false) bool sidebarFolded,

    /// The language of the account that is open, or null to follow the device.
    String? language,

    /// The account that opens with the app.
    String? accountId,
  }) = _DeviceSettings;
}
