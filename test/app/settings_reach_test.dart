import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/app_icon.dart';
import 'package:namaa/app/widgets/namaa_glass.dart';
import 'package:namaa/app/widgets/namaa_haptics.dart';
import 'package:namaa/app/widgets/namaa_theme_change.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/settings/app_icon_color.dart';
import 'package:namaa/foundation/settings/device_settings.dart';
import 'package:namaa/foundation/settings/device_settings_cubit.dart';

import '../support/app_host.dart';
import '../support/namaa_host.dart';

/// Where the pages of the app are.
BuildContext _page(WidgetTester tester) =>
    tester.element(find.byType(Scaffold).first);

/// Signed in, so the app opens on a page that rests.
TestAccount _someone() => TestAccount(SignedIn(SomeAccount()));

void main() {
  testWidgets('the first frame has the saved theme and language', (
    tester,
  ) async {
    await pumpApp(
      tester,
      account: _someone(),
      settings: testSettings(
        const DeviceSettings(theme: ThemeMode.dark, language: 'ar'),
      ),
    );
    expect(Theme.of(_page(tester)).brightness, Brightness.dark);
    expect(Localizations.localeOf(_page(tester)), const Locale('ar'));
    expect(Directionality.of(_page(tester)), TextDirection.rtl);
    await finishLaunch(tester);
  });

  testWidgets('without a saved language the app follows the device', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('ar', 'EG')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await pumpApp(tester, account: _someone());
    expect(Localizations.localeOf(_page(tester)), const Locale('ar'));
    tester.platformDispatcher.localesTestValue = const [Locale('en', 'GB')];
    await tester.pumpAndSettle();
    expect(Localizations.localeOf(_page(tester)), const Locale('en'));
    await finishLaunch(tester);
  });

  testWidgets('a new theme spreads over the old one', (tester) async {
    final settings = testSettings(const DeviceSettings(theme: ThemeMode.light));
    await pumpApp(tester, account: _someone(), settings: settings);
    await finishLaunch(tester);
    Finder old() => find.byWidgetPredicate(
      (w) => w is CustomPaint && '${w.painter}'.contains('_OldColors'),
    );
    NamaaThemeChange.run(
      _page(tester),
      () =>
          unawaited(settings.change((s) => s.copyWith(theme: ThemeMode.dark))),
    );
    await tester.pump();
    expect(Theme.of(_page(tester)).brightness, Brightness.dark);
    await tester.pump(const Duration(milliseconds: 200));
    expect(old(), findsOneWidget);
    await tester.pumpAndSettle();
    expect(old(), findsNothing);
  });

  testWidgets('vibrations and solid glass reach the components', (
    tester,
  ) async {
    final haptics = recordHaptics(tester);
    final settings = testSettings();
    await pumpApp(tester, account: _someone(), settings: settings);
    await finishLaunch(tester);
    NamaaHaptics.light(_page(tester));
    expect(haptics, hasLength(1));
    expect(NamaaGlass.isSolid(_page(tester)), isFalse);

    unawaited(
      settings.change((s) => s.copyWith(haptics: false, solidGlass: true)),
    );
    await tester.pumpAndSettle();
    NamaaHaptics.light(_page(tester));
    expect(haptics, hasLength(1));
    expect(NamaaGlass.isSolid(_page(tester)), isTrue);
  });

  group('the icon', () {
    Future<(List<Object?>, DeviceSettingsCubit)> start(
      WidgetTester tester,
      TargetPlatform platform,
    ) async {
      final sent = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        appIconChannel,
        (call) async {
          sent.add(call.arguments);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          appIconChannel,
          null,
        ),
      );
      debugDefaultTargetPlatformOverride = platform;
      final settings = testSettings(
        const DeviceSettings(icon: AppIconColor.sand, theme: ThemeMode.light),
      );
      await pumpApp(tester, account: _someone(), settings: settings);
      await finishLaunch(tester);
      return (sent, settings);
    }

    testWidgets('is given to Windows again at every start, and in the dark', (
      tester,
    ) async {
      final (sent, settings) = await start(tester, TargetPlatform.windows);
      expect(sent, ['assets/app_icons/sand_light.ico']);
      unawaited(settings.change((s) => s.copyWith(theme: ThemeMode.dark)));
      await tester.pumpAndSettle();
      expect(sent.last, 'assets/app_icons/sand_dark.ico');
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('is given to an iPhone only when it changes', (tester) async {
      final (sent, settings) = await start(tester, TargetPlatform.iOS);
      unawaited(settings.change((s) => s.copyWith(theme: ThemeMode.dark)));
      await tester.pumpAndSettle();
      expect(sent, isEmpty);
      unawaited(settings.change((s) => s.copyWith(icon: AppIconColor.blue)));
      await tester.pumpAndSettle();
      expect(sent, ['blue']);
      debugDefaultTargetPlatformOverride = null;
    });
  });
}
