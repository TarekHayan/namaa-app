import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/app/app_icon.dart';
import 'package:namaa/foundation/settings/app_icon_color.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  void device(TargetPlatform platform, List<Object?> sent, {String? icon}) {
    debugDefaultTargetPlatformOverride = platform;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    binding.defaultBinaryMessenger.setMockMethodCallHandler(appIconChannel, (
      call,
    ) async {
      if (call.method == 'get') return icon;
      sent.add(call.arguments);
      return null;
    });
    addTearDown(
      () => binding.defaultBinaryMessenger.setMockMethodCallHandler(
        appIconChannel,
        null,
      ),
    );
  }

  test('every color has its files in both modes', () {
    for (final icon in AppIconColor.values) {
      for (final dark in [false, true]) {
        expect(File(icon.image(dark: dark)).existsSync(), isTrue);
        expect(File(icon.windowIcon(dark: dark)).existsSync(), isTrue);
      }
    }
  });

  test('a phone gets the name, a Windows computer gets the file', () async {
    final sent = <Object?>[];
    device(TargetPlatform.iOS, sent, icon: 'sand');
    expect(await currentAppIcon(), AppIconColor.sand);
    await setAppIcon(AppIconColor.blue, dark: true);
    device(TargetPlatform.windows, sent);
    expect(await currentAppIcon(), AppIconColor.original);
    await setAppIcon(AppIconColor.blue, dark: true);
    expect(sent, ['blue', 'assets/app_icons/blue_dark.ico']);
  });

  test('a device that cannot change it keeps working', () async {
    device(TargetPlatform.android, []);
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      appIconChannel,
      (_) => throw PlatformException(code: 'icon_not_set'),
    );
    await setAppIcon(AppIconColor.green, dark: false);
    expect(await currentAppIcon(), AppIconColor.original);
  });
}
