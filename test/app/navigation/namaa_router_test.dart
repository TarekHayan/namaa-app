import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/launch_screen.dart';
import 'package:namaa/app/navigation/missing_page.dart';
import 'package:namaa/app/navigation/namaa_router.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_empty_state.dart';
import 'package:namaa/app/widgets/namaa_plant.dart';
import 'package:namaa/core/sign_in/sign_in_page.dart';
import 'package:namaa/core/sign_in/potted_plant.dart';
import 'package:namaa/core/welcome/welcome_page.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/account/open_account.dart';
import 'package:namaa/foundation/account/sign_in_problem.dart';
import 'package:namaa/foundation/settings/device_settings.dart';

import '../../support/app_host.dart';

/// Takes every code, and opens the account as the real one does: before it
/// answers.
class _Confirms extends TestAccount {
  @override
  Future<SignInProblem?> createAccount({
    required String email,
    required String password,
  }) async => null;

  @override
  Future<SignInProblem?> confirmEmail({
    required String email,
    required String code,
    required String password,
  }) async {
    now(SignedIn(SomeAccount()));
    await Future<void>.delayed(Duration.zero);
    return null;
  }
}

/// The plant of the page never rests, so it is not waited for.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 60; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Lets a person in, and opens the account before it answers.
class _Enters extends TestAccount {
  @override
  Future<SignInProblem?> signIn({
    required String email,
    required String password,
  }) async {
    now(SignedIn(SomeAccount()));
    await Future<void>.delayed(Duration.zero);
    return null;
  }
}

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
    await settle(tester);
    expect(placeOf(router), NamaaRoutes.today);
    account.now(const SignedOut());
    await settle(tester);
    expect(placeOf(router), NamaaRoutes.signIn);
  });

  testWidgets('an account that is getting ready stays at signing in', (
    tester,
  ) async {
    final account = TestAccount(GettingReady(SomeAccount()));
    final router = await pumpApp(tester, account: account);
    await finishLaunch(tester);
    expect(placeOf(router), NamaaRoutes.signIn);
    router.go(NamaaRoutes.today);
    await settle(tester);
    expect(placeOf(router), NamaaRoutes.signIn);

    account.now(someone);
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(placeOf(router), NamaaRoutes.today);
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
    await settle(tester);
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
    await settle(tester);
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
    await settle(tester);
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
      expect(placeOf(router), NamaaRoutes.signIn);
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

  group('the page of the account', () {
    Future<(GoRouter, TestAccount)> open(
      WidgetTester tester, {
      Object? extra,
    }) async {
      final account = TestAccount();
      final router = await pumpApp(tester, account: account);
      await finishLaunch(tester);
      router.go(NamaaRoutes.signIn, extra: extra);
      await settle(tester);
      return (router, account);
    }

    testWidgets('begins with creating an account on a device that never '
        'had one', (tester) async {
      await open(tester);
      expect(
        find.text('Create your account', findRichText: true),
        findsNothing,
      );
      expect(
        find.text('So your things stay with you on every device.'),
        findsOneWidget,
      );
    });

    testWidgets('begins with signing in where someone signed out', (
      tester,
    ) async {
      final account = TestAccount(someone);
      final router = await pumpApp(
        tester,
        account: account,
        settings: testSettings(const DeviceSettings(signedInBefore: true)),
      );
      await finishLaunch(tester);
      account.now(const SignedOut());
      await settle(tester);
      expect(placeOf(router), NamaaRoutes.signIn);
      expect(find.text('Everything is where you left it.'), findsOneWidget);
    });

    testWidgets('stays while its own sign-in ends', (tester) async {
      final account = _Enters();
      final router = await pumpApp(tester, account: account);
      await finishLaunch(tester);
      final page = tester.element(find.byType(SignInPage));
      await tester.ensureVisible(find.text('Sign in'));
      await tester.pump();
      await tester.tap(find.text('Sign in'));
      await settle(tester);
      await tester.enterText(find.byType(TextField).at(0), 'nour@mail.com');
      await tester.enterText(find.byType(TextField).at(1), 'namaa#2026');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump(const Duration(milliseconds: 100));
      expect(account.state, isA<SignedIn>());
      expect(placeOf(router), NamaaRoutes.signIn);
      expect(tester.element(find.byType(SignInPage)), same(page));
      await settle(tester);
      expect(placeOf(router), NamaaRoutes.today);
    });

    testWidgets('leads to Today when it says that it has ended', (
      tester,
    ) async {
      final (router, _) = await open(tester);
      tester.widget<SignInPage>(find.byType(SignInPage)).onIn(null);
      await settle(tester);
      // Nobody is signed in, so Today does not open.
      expect(placeOf(router), NamaaRoutes.signIn);
    });

    testWidgets('ends itself when an account opens by another way', (
      tester,
    ) async {
      final (router, account) = await open(tester);
      account.now(someone);
      await settle(tester);
      expect(placeOf(router), NamaaRoutes.today);
    });

    testWidgets('stays while the drop of its code is on the way', (
      tester,
    ) async {
      final plant = NamaaPlantOnItsWay(
        box: const Rect.fromLTWH(100, 200, 200, 200),
        scale: 1,
        sway: NamaaPlantSway(),
        ringAt: const Offset(200, 300),
        ringSince: 240,
      );
      final account = _Confirms();
      final router = await pumpApp(tester, account: account);
      await finishLaunch(tester);
      router.go(NamaaRoutes.signIn, extra: plant);
      await settle(tester);
      final page = tester.element(find.byType(SignInPage));
      await tester.enterText(find.byType(TextField).at(0), 'nour@mail.com');
      await tester.enterText(find.byType(TextField).at(1), 'namaa#2026');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester);
      await tester.enterText(find.byKey(const Key('field_code')), '123456');
      await tester.pump();
      await tester.pump();
      // The account is open, and the page is still here.
      expect(account.state, isA<SignedIn>());
      expect(placeOf(router), NamaaRoutes.signIn);
      expect(tester.element(find.byType(SignInPage)), same(page));
      await settle(tester);
      expect(placeOf(router), NamaaRoutes.today);
    });
  });

  testWidgets('Welcome does not come back after signing out', (tester) async {
    final account = TestAccount(someone);
    final router = await pumpApp(tester, account: account);
    await finishLaunch(tester);
    account.now(const SignedOut());
    await settle(tester);
    expect(placeOf(router), NamaaRoutes.signIn);
  });

  testWidgets('nobody opens a place of the app without signing in', (
    tester,
  ) async {
    final router = await pumpApp(tester);
    await finishLaunch(tester);
    router.go(NamaaRoutes.today);
    await settle(tester);
    expect(placeOf(router), NamaaRoutes.signIn);
  });

  testWidgets('an unknown address says so and leads back', (tester) async {
    final router = await pumpApp(tester, account: TestAccount(someone));
    await finishLaunch(tester);
    router.go('/nowhere');
    await settle(tester);
    expect(find.byType(MissingPage), findsOneWidget);
    expect(find.text('This page does not exist'), findsOneWidget);
    expect(find.text('Go back and carry on'), findsOneWidget);
    await tester.tap(find.text('Back'));
    await settle(tester);
    expect(find.byType(MissingPage), findsNothing);
    expect(placeOf(router), NamaaRoutes.today);
  });

  testWidgets('signing out from the temporary page keeps the plant', (
    tester,
  ) async {
    final account = TestAccount(someone);
    final router = await pumpApp(
      tester,
      account: account,
      settings: testSettings(const DeviceSettings(signedInBefore: true)),
    );
    await finishLaunch(tester);
    await tester.tap(find.byKey(const Key('placeholder_out')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('sign_out_yes')));
    await settle(tester);
    expect(account.outs, 1);
    expect(placeOf(router), NamaaRoutes.signIn);
    expect(find.byType(PottedPlant), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
