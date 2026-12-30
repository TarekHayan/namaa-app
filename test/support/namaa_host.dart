import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/namaa_localizations.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_theme.dart';
import 'package:namaa/l10n/namaa_strings.dart';

const mobile = TargetPlatform.iOS;
const desktop = TargetPlatform.windows;

/// Shows [child] in one of the two designs, as the app would.
Future<void> pumpNamaa(
  WidgetTester tester,
  Widget child, {
  required TargetPlatform platform,
  Brightness brightness = Brightness.light,
  String language = 'ar',
  double textScale = 1,
  bool still = false,
  bool highContrast = false,
  Size? size,
  bool center = true,
}) async {
  tester.view
    ..physicalSize =
        size ??
        (platform == mobile ? const Size(390, 844) : const Size(1200, 800))
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      themeAnimationStyle: AnimationStyle.noAnimation,
      theme: namaaTheme(brightness).copyWith(platform: platform),
      locale: Locale(language),
      supportedLocales: NamaaStrings.supportedLocales,
      localizationsDelegates: namaaLocalizations,
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: still,
          highContrast: highContrast,
        ),
        child: app!,
      ),
      home: Scaffold(
        body: center
            ? Center(
                child: Padding(padding: const EdgeInsets.all(16), child: child),
              )
            : child,
      ),
    ),
  );
}

/// Records the vibrations of the device.
List<String> recordHaptics(WidgetTester tester) {
  // Ticks keep their distance by a real clock, which the tests of a file share:
  // on a fast computer the last tick of the test before would swallow the first.
  sleep(NamaaTiming.hapticGap);
  final haptics = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        haptics.add('${call.arguments}'.split('.').last);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return haptics;
}
