import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/launch_screen.dart';
import 'package:namaa/app/navigation/missing_page.dart';
import 'package:namaa/app/navigation/namaa_router.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_empty_state.dart';
import 'package:namaa/app/widgets/namaa_plant.dart';
import 'package:namaa/core/sign_in/potted_plant.dart';
import 'package:namaa/core/welcome/welcome_page.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/account/open_account.dart';
import 'package:namaa/foundation/settings/device_settings.dart';

import '../../support/app_host.dart';

void main() {
  final someone = SignedIn(SomeAccount());

  testWidgets('the launch leads to signing in when nobody is signed in', (
    tester,
  ) async {
    final router = await pumpApp(tester);
    expect(placeOf(router), NamaaRoutes.launch);
    await finishLaunch(tester);
    expect(placeOf(router), NamaaRoutes.signIn);
  });

  testWidgets('the launch leads to Today when someone is signed in', (
    tester,
  ) async {
    final router = await pumpApp(tester, account: TestAccount(someone));
    await finishLaunch(tester);
    expect(placeOf(router), NamaaRoutes.today);
  });

  testWidgets('signing in and out moves between the two', (tester) async {
    final account = TestAccount();
    final router = await pumpApp(tester, account: account);
    await finishLaunch(tester);
    account.now(someone);
    await tester.pumpAndSettle();
    expect(placeOf(router), NamaaRoutes.today);
    account.now(const SignedOut());
    await tester.pumpAndSettle();
    expect(placeOf(router), NamaaRoutes.signIn);
  });

  testWidgets('signing in during the launch does not cut it short', (
    tester,
  ) async {
    final account = TestAccount();
    final router = await pumpApp(tester, account: account);
    account.now(someone);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(LaunchScreen), findsOneWidget);
    await finishLaunch(tester);
    expect(placeOf(router), NamaaRoutes.today);
  });

  testWidgets('the launch waits until it is known who uses the app', (
    tester,
  ) async {
    final account = TestAccount(const AccountOpening());
    final router = await pumpApp(tester, account: account);
    await finishLaunch(tester);
    expect(placeOf(router), NamaaRoutes.launch);
    account.now(someone);
    await tester.pumpAndSettle();
    expect(placeOf(router), NamaaRoutes.today);
  });

  testWidgets('an account that does not open can be tried again', (
    tester,
  ) async {
    final account = TestAccount(const AccountFailed());
    final router = await pumpApp(tester, account: account);
    await finishLaunch(tester);
    expect(placeOf(router), NamaaRoutes.accountFailed);
    expect(find.text('Your account did not open'), findsOneWidget);

    await tester.tap(find.byType(NamaaButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    // Once on the page, once in the toast.
    expect(find.text('Your account did not open'), findsNWidgets(2));

    account.opensAs = someone;
    await tester.tap(find.byType(NamaaButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final page = tester.widget<NamaaErrorState>(find.byType(NamaaErrorState));
    expect(page.status, NamaaRetryStatus.solved);
    await tester.pumpAndSettle();
    expect(placeOf(router), NamaaRoutes.today);
  });

  testWidgets('the places give the account, and leave it when they are gone', (
    tester,
  ) async {
    final open = SomeAccount();
    final account = TestAccount(SignedIn(open));
    await pumpApp(tester, account: account);
    await finishLaunch(tester);
    final place = tester.element(find.text('Namaa'));
    expect(place.read<OpenAccount>(), same(open));
    expect(open.places, 1);

    account.now(const SignedOut());
    await tester.pumpAndSettle();
    expect(open.places, 0);
  });

  group('on a new device', () {
    testWidgets('Welcome opens at once, without the launch', (tester) async {
      final router = await pumpApp(
        tester,
        settings: testSettings(const DeviceSettings(), true),
      );
      expect(placeOf(router), NamaaRoutes.welcome);
      await tester.pump(const Duration(seconds: 5));
      expect(placeOf(router), NamaaRoutes.welcome);
    });

    testWidgets('after Welcome comes the page that makes an account', (
      tester,
    ) async {
      final settings = testSettings(const DeviceSettings(), true);
      final router = await pumpApp(tester, settings: settings);
      await settings.change((now) => now.copyWith(welcomePassed: true));
      final plant = NamaaPlantOnItsWay(
        box: const Rect.fromLTWH(100, 200, 200, 200),
        scale: 1,
        sway: NamaaPlantSway(),
        ringAt: const Offset(200, 300),
        ringSince: 240,
      );
      tester.widget<WelcomePage>(find.byType(WelcomePage)).onStart(plant);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(placeOf(router), NamaaRoutes.createAccount);
      // It takes the place of Welcome at once, and the plant goes on in it.
      expect(find.byType(WelcomePage), findsNothing);
      expect(
        tester.widget<PottedPlant>(find.byType(PottedPlant)).from,
        same(plant),
      );
      expect(router.canPop(), isFalse);
    });

    testWidgets('someone who is signed in does not see Welcome', (
      tester,
    ) async {
      final router = await pumpApp(
        tester,
        account: TestAccount(someone),
        settings: testSettings(const DeviceSettings(accountId: 'a'), true),
      );
      await finishLaunch(tester);
      expect(placeOf(router), NamaaRoutes.today);
    });
  });

  testWidgets('Welcome does not come back after signing out', (tester) async {
    final account = TestAccount(someone);
    final router = await pumpApp(tester, account: account);
    await finishLaunch(tester);
    account.now(const SignedOut());
    await tester.pumpAndSettle();
    expect(placeOf(router), NamaaRoutes.signIn);
  });

  testWidgets('nobody opens a place of the app without signing in', (
    tester,
  ) async {
    final router = await pumpApp(tester);
    await finishLaunch(tester);
    router.go(NamaaRoutes.today);
    await tester.pumpAndSettle();
    expect(placeOf(router), NamaaRoutes.signIn);
  });

  testWidgets('an unknown address says so and leads back', (tester) async {
    final router = await pumpApp(tester, account: TestAccount(someone));
    await finishLaunch(tester);
    router.go('/nowhere');
    await tester.pumpAndSettle();
    expect(find.byType(MissingPage), findsOneWidget);
    expect(find.text('This page does not exist'), findsOneWidget);
    expect(find.text('Go back and carry on'), findsOneWidget);
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(MissingPage), findsNothing);
    expect(placeOf(router), NamaaRoutes.today);
  });
}
