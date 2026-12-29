import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/launch_screen.dart';
import 'package:namaa/app/theme/identity_tokens.dart';
import 'package:namaa/core/sign_in/sign_in_page.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/environment.dart';
import 'package:namaa/main.dart';

import '../support/app_host.dart';

/// Signed in, so the app opens on a page that rests.
TestAccount _someone() => TestAccount(SignedIn(SomeAccount()));

void main() {
  testWidgets('NamaaApp plays the launch once, then opens the app', (
    tester,
  ) async {
    await pumpApp(tester, account: _someone());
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

  testWidgets('the first page fades in over the resting mark', (tester) async {
    await pumpApp(tester);
    await tester.pump(IdentityMotion.launchLead);
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pump(IdentityMotion.launchRest);
    await tester.pump();
    await tester.pump(IdentityMotion.launchFade ~/ 2);
    expect(find.byType(LaunchScreen), findsOneWidget);
    final fade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.byType(SignInPage),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(fade.opacity.value, moreOrLessEquals(0.5, epsilon: 0.1));
    // The plant of the page never rests, so it is not waited for.
    await tester.pump(const Duration(seconds: 3));
  });

  for (final brightness in Brightness.values) {
    testWidgets('system bars match the page in ${brightness.name} mode', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pumpApp(tester, account: _someone());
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
      await finishLaunch(tester);
    });
  }

  testWidgets('a build without its settings names the missing one', (
    tester,
  ) async {
    await tester.pumpWidget(
      const UnfinishedBuild(MissingSetting(NamaaEnvironment.urlSetting)),
    );
    expect(find.textContaining('NAMAA_SERVER_URL'), findsOneWidget);
  });
}
