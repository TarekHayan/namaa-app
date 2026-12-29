import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:namaa/foundation/settings/app_icon_color.dart';
import 'package:namaa/foundation/settings/device_settings.dart';
import 'package:namaa/foundation/settings/device_settings_cubit.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

import '../../support/heard_errors.dart';

/// A device whose preferences file is broken.
base class _Broken extends InMemorySharedPreferencesAsync {
  _Broken() : super.empty();

  @override
  Future<Map<String, Object>> getPreferences(
    GetPreferencesParameters parameters,
    SharedPreferencesOptions options,
  ) => throw const FormatException('not JSON');
}

void main() {
  final heard = HeardErrors();

  setUp(() {
    heard.errors.clear();
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  Future<DeviceSettingsCubit> open() async {
    final settings = await DeviceSettingsCubit.load(heard);
    addTearDown(settings.close);
    return settings;
  }

  const changed = DeviceSettings(
    theme: ThemeMode.dark,
    icon: AppIconColor.sunset,
    haptics: false,
    solidGlass: true,
    sidebarFolded: true,
    welcomePassed: true,
    signedInBefore: true,
    endedByServer: true,
    language: 'en',
    accountId: 'someone',
  );

  test('a new device has the usual settings', () async {
    expect((await open()).state, const DeviceSettings());
    expect(heard.errors, isEmpty);
  });

  test('every setting is the same after closing the app', () async {
    await (await open()).change((_) => changed);
    expect((await open()).state, changed);
  });

  test('a setting that was taken back is gone after closing', () async {
    final settings = await open();
    await settings.change((_) => changed);
    await settings.change((s) => s.copyWith(language: null, accountId: null));
    final now = (await open()).state;
    expect(now.language, isNull);
    expect(now.accountId, isNull);
    expect(now.theme, ThemeMode.dark);
  });

  test(
    'two changes in a row show at once and are both saved in order',
    () async {
      final settings = await open();
      final first = settings.change((s) => s.copyWith(theme: ThemeMode.light));
      final second = settings.change((s) => s.copyWith(theme: ThemeMode.dark));
      expect(settings.state.theme, ThemeMode.dark);
      await Future.wait([first, second]);
      expect((await open()).state.theme, ThemeMode.dark);
    },
  );

  test('a value that cannot be read falls back, and the others stay', () async {
    const nowhere = SharedPreferencesOptions();
    final store = SharedPreferencesAsyncPlatform.instance!;
    await store.setString('device.theme', 'purple', nowhere);
    await store.setString('device.icon', 'plaid', nowhere);
    await store.setString('device.haptics', 'maybe', nowhere);
    await store.setBool('device.language', true, nowhere);
    await store.setBool('device.sidebarFolded', true, nowhere);
    expect((await open()).state, const DeviceSettings(sidebarFolded: true));
  });

  test(
    'a device that cannot read any gets the usual ones and a report',
    () async {
      SharedPreferencesAsyncPlatform.instance = _Broken();
      expect((await open()).state, const DeviceSettings());
      expect(heard.errors, [isA<FormatException>()]);
    },
  );
}
