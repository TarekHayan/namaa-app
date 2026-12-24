import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/launch_screen.dart';
import 'package:namaa/app/theme/identity_tokens.dart';
import 'package:namaa/main.dart';

void main() {
  testWidgets('NamaaApp plays the launch once, then opens the app', (
    tester,
  ) async {
    await tester.pumpWidget(const NamaaApp());
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).title, 'Namaa');

    await tester.pump(IdentityMotion.launchLead);
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(LaunchScreen), findsOneWidget);
    expect(find.text('Namaa'), findsNothing);

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(IdentityMotion.launchRest);
    await tester.pumpAndSettle();
    expect(find.byType(LaunchScreen), findsNothing);
    expect(find.text('Namaa'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('system bars match the page in ${brightness.name} mode', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await tester.pumpWidget(const NamaaApp());
      await tester.pumpAndSettle();

      final dark = brightness == Brightness.dark;
      final colors = dark ? IdentityColors.dark : IdentityColors.light;
      final bars = SystemChrome.latestStyle!;
      expect(bars.statusBarColor, Colors.transparent);
      expect(bars.systemNavigationBarColor, colors.background);
      expect(
        bars.statusBarIconBrightness,
        dark ? Brightness.light : Brightness.dark,
      );
      await tester.pump(IdentityMotion.launchLead);
      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pump(IdentityMotion.launchRest);
      await tester.pumpAndSettle();
    });
  }
}
