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

    /// The start button of Welcome was pressed. Welcome never shows again on
    /// this device, also not after signing out.
    @Default(false) bool welcomePassed,

    /// An account was open here once, so the app asks to sign in and no longer
    /// to make one. Signing out keeps it. The account tells it to the pages.
    @Default(false) bool signedInBefore,

    /// The server signed this device out. Signing in says so until somebody
    /// enters, or signs out by themself. The account tells it to the pages.
    @Default(false) bool endedByServer,

    /// The language of the account that is open, or the last one that was used
    /// here. Null follows the device.
    String? language,

    /// The account that opens with the app.
    String? accountId,
  }) = _DeviceSettings;
}
