import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:namaa/foundation/errors/error_reporter.dart';
import 'package:namaa/foundation/settings/app_icon_color.dart';
import 'package:namaa/foundation/settings/device_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the settings of this device in the preferences of its system.
@singleton
class DeviceSettingsCubit extends Cubit<DeviceSettings> {
  DeviceSettingsCubit(super.saved) : _store = SharedPreferencesAsync();

  /// A value that cannot be read is replaced by the default.
  @FactoryMethod(preResolve: true)
  static Future<DeviceSettingsCubit> load(ErrorReporter reporter) async {
    try {
      final saved = await SharedPreferencesAsync().getAll(allowList: _keys);
      return DeviceSettingsCubit(_read(saved));
    } on Object catch (e, stack) {
      reporter.report(e, stack);
      return DeviceSettingsCubit(const DeviceSettings());
    }
  }

  final SharedPreferencesAsync _store;
  Future<void> _saving = Future.value();

  /// Shows the change at once. The future ends when it is saved.
  Future<void> change(DeviceSettings Function(DeviceSettings now) change) {
    final before = _write(state);
    emit(change(state));
    final after = _write(state);
    // One at a time: on a computer every save writes the whole file again.
    final save = _saving.then((_) async {
      for (final key in _keys) {
        if (after[key] == before[key]) continue;
        switch (after[key]) {
          case null:
            await _store.remove(key);
          case final bool value:
            await _store.setBool(key, value);
          case final value:
            await _store.setString(key, '$value');
        }
      }
    });
    _saving = save.then<void>((_) {}, onError: (_) {});
    return save;
  }

  static const _theme = 'device.theme';
  static const _icon = 'device.icon';
  static const _haptics = 'device.haptics';
  static const _solidGlass = 'device.solidGlass';
  static const _sidebarFolded = 'device.sidebarFolded';
  static const _welcomePassed = 'device.welcomePassed';
  static const _signedInBefore = 'device.signedInBefore';
  static const _endedByServer = 'device.endedByServer';
  static const _language = 'device.language';
  static const _account = 'device.account';
  static final _keys = _write(const DeviceSettings()).keys.toSet();

  /// Every setting has its line here, also one without a value.
  static Map<String, Object?> _write(DeviceSettings settings) => {
    _theme: settings.theme.name,
    _icon: settings.icon.name,
    _haptics: settings.haptics,
    _solidGlass: settings.solidGlass,
    _sidebarFolded: settings.sidebarFolded,
    _welcomePassed: settings.welcomePassed,
    _signedInBefore: settings.signedInBefore,
    _language: settings.language,
    // Saved before the account, which is what tells that it was left.
    _endedByServer: settings.endedByServer,
    _account: settings.accountId,
  };

  static DeviceSettings _read(Map<String, Object?> saved) {
    const usual = DeviceSettings();
    T read<T>(String key, T otherwise) => switch (saved[key]) {
      final T value => value,
      _ => otherwise,
    };
    return DeviceSettings(
      theme: ThemeMode.values.asNameMap()[saved[_theme]] ?? usual.theme,
      icon: AppIconColor.values.asNameMap()[saved[_icon]] ?? usual.icon,
      haptics: read(_haptics, usual.haptics),
      solidGlass: read(_solidGlass, usual.solidGlass),
      sidebarFolded: read(_sidebarFolded, usual.sidebarFolded),
      welcomePassed: read(_welcomePassed, usual.welcomePassed),
      signedInBefore: read(_signedInBefore, usual.signedInBefore),
      endedByServer: read(_endedByServer, usual.endedByServer),
      language: read(_language, usual.language),
      accountId: read(_account, usual.accountId),
    );
  }
}
