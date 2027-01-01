import 'dart:async';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/launch_screen.dart';
import 'package:namaa/app/namaa_database.dart';
import 'package:namaa/app/namaa_voice.dart';
import 'package:namaa/app/navigation/namaa_router.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft_store.dart';
import 'package:namaa/core/onboarding/onboarding_page.dart';
import 'package:namaa/core/sign_in/sign_in_page.dart';
import 'package:namaa/foundation/account/about_user.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/account/open_account.dart';
import 'package:namaa/foundation/settings/device_settings.dart';
import 'package:namaa/foundation/sync/sync_schema.dart';

import '../../support/app_host.dart';
import '../../support/namaa_host.dart';

const _id = '6f9c2a52-6d0e-4a57-9c55-9a3b1d1f0c11';

const _date = OnboardingDraft(
  step: OnboardingStep.birthDate,
  firstName: 'Sara',
  familyName: 'Hassan',
  gender: Gender.female,
);

/// The whole app, with an account over a real database that stays in memory.
class _App {
  _App(this.tester, this.account, this.who, this.router);

  final WidgetTester tester;
  final OpenAccount account;
  final TestAccount who;
  final GoRouter router;

  String get place => placeOf(router);

  Future<OnboardingDraft?> kept() => OnboardingDraftStore(account).read();

  /// The plants and the cursor never rest, so they are not waited for.
  Future<void> rest() async {
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> close() async {
    await _close(tester, account);
    debugDefaultTargetPlatformOverride = null;
  }
}

/// Takes the app away and closes the file, while the time of the test still
/// runs, which the closing needs.
Future<void> _close(WidgetTester tester, OpenAccount account) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
  var closed = false;
  unawaited(account.db.close().then((_) => closed = true));
  for (var i = 0; i < 20 && !closed; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(closed, isTrue, reason: 'the file did not close');
}

OpenAccount _account() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final db = NamaaDatabase(
    NativeDatabase.memory(setup: (raw) => addAccountFunctions(raw, _id)),
  );
  return OpenAccount(id: _id, db: db, sync: FakeSync());
}

/// Starts the app on [platform] with who [state] says, once the launch is over.
Future<_App> _open(
  WidgetTester tester, {
  AccountState Function(OpenAccount account)? state,
  TargetPlatform platform = mobile,
  String language = 'en',
  OnboardingDraft? draft,
  bool rest = true,
}) async {
  debugDefaultTargetPlatformOverride = platform;
  tester.view
    ..physicalSize = platform == mobile
        ? const Size(390, 844)
        : const Size(1280, 720)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final account = _account();
  if (draft != null) await OnboardingDraftStore(account).write(draft);
  final who = TestAccount(state?.call(account) ?? Onboarding(account));
  final router = await pumpApp(
    tester,
    account: who,
    settings: testSettings(DeviceSettings(language: language)),
  );
  if (rest) {
    await finishLaunch(tester);
  } else {
    // Only until the page has come.
    for (var i = 0; i < 200; i++) {
      if (find.byType(OnboardingPage).evaluate().isNotEmpty) break;
      await tester.pump(const Duration(milliseconds: 50));
    }
  }
  final app = _App(tester, account, who, router);
  if (rest) await app.rest();
  return app;
}

void main() {
  for (final platform in [mobile, TargetPlatform.windows]) {
    for (final (language, out) in [
      ('ar', 'تسجيل الخروج'),
      ('en', 'Sign out'),
    ]) {
      final where = '$platform $language';

      testWidgets('onboarding opens at launch and nothing else is reached, '
          '$where', (tester) async {
        final app = await _open(tester, platform: platform, language: language);
        expect(app.place, NamaaRoutes.onboarding);
        expect(find.byType(OnboardingPage), findsOneWidget);
        for (final place in [
          NamaaRoutes.today,
          NamaaRoutes.welcome,
          NamaaRoutes.launch,
          NamaaRoutes.accountFailed,
        ]) {
          app.router.go(place);
          await app.rest();
          expect(app.place, NamaaRoutes.onboarding, reason: place);
        }
        await app.close();
      });

      testWidgets('sign out from the first step, $where', (tester) async {
        final app = await _open(tester, platform: platform, language: language);
        await tester.tap(find.text(out));
        await app.rest();
        await tester.tap(find.byKey(const Key('sign_out_yes')));
        await app.rest();
        expect(app.who.outs, 1);
        expect(app.place, NamaaRoutes.signIn);
        expect(find.byType(OnboardingPage), findsNothing);
        expect(tester.takeException(), isNull);
        await app.close();
      });

      testWidgets('finishing opens the app once, after its ending, $where', (
        tester,
      ) async {
        final app = await _open(
          tester,
          platform: platform,
          language: language,
          draft: _date,
        );
        final places = <String>[];
        app.router.routerDelegate.addListener(
          () => places.add(app.router.state.matchedLocation),
        );
        final button = find.byKey(const Key('finish_button'));
        await tester.ensureVisible(button);
        await tester.pump();
        await tester.tap(button);
        await tester.pump(const Duration(milliseconds: 50));
        // As the real account says once the answers are saved.
        app.who.now(SignedIn(app.account));
        await tester.pump(const Duration(milliseconds: 100));
        expect(app.place, NamaaRoutes.onboarding);
        await app.rest();
        expect(app.place, NamaaRoutes.today);
        expect(places.where((p) => p == NamaaRoutes.today), hasLength(1));
        expect(await app.kept(), isNull);
        await app.close();
      });
    }

    testWidgets('onboarding opens after signing in, $platform', (tester) async {
      final app = await _open(
        tester,
        platform: platform,
        state: (_) => const SignedOut(),
      );
      expect(app.place, NamaaRoutes.signIn);
      app.who.now(Onboarding(app.account));
      await app.rest();
      expect(app.place, NamaaRoutes.onboarding);
      await app.close();
    });

    testWidgets('onboarding opens after the data has arrived, $platform', (
      tester,
    ) async {
      final app = await _open(
        tester,
        platform: platform,
        state: GettingReady.new,
      );
      expect(app.place, NamaaRoutes.signIn);
      app.who.now(Onboarding(app.account));
      await app.rest();
      expect(app.place, NamaaRoutes.onboarding);
      await app.close();
    });
  }

  for (final platform in [
    TargetPlatform.iOS,
    TargetPlatform.windows,
    TargetPlatform.macOS,
  ]) {
    testWidgets('after signing in, the page comes over it and the opening '
        'plays, $platform', (tester) async {
      final app = await _open(
        tester,
        platform: platform,
        state: (_) => const SignedOut(),
      );
      app.who.now(Onboarding(app.account));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      // Signing in is still under it, on its way out.
      expect(find.byType(SignInPage), findsOneWidget);
      expect(
        tester.widget<OnboardingPage>(find.byType(OnboardingPage)).over,
        true,
      );
      // One language button covers the other, so it does not seem to move.
      final buttons = find.byKey(const Key('language_button'));
      expect(buttons, findsNWidgets(2));
      expect(tester.getRect(buttons.first), tester.getRect(buttons.last));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();
      expect(find.byType(SignInPage), findsNothing);
      expect(find.byKey(const Key('opening')), findsOneWidget);
      await app.rest();
      expect(find.byKey(const Key('opening')), findsNothing);
      expect(find.byKey(const Key('field_first')), findsOneWidget);
      await app.close();
    });
  }

  testWidgets('after the launch the opening plays, and Android back closes '
      'the app in it', (tester) async {
    var closed = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') closed++;
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final app = await _open(
      tester,
      platform: TargetPlatform.android,
      rest: false,
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('opening')), findsOneWidget);
    expect(
      tester.widget<OnboardingPage>(find.byType(OnboardingPage)).over,
      false,
    );
    await tester.binding.handlePopRoute();
    expect(closed, 1);
    await app.rest();
    await app.close();
  });

  testWidgets('the app opens only once the account says so', (tester) async {
    final app = await _open(tester, draft: _date);
    await tester.tap(find.byKey(const Key('finish_button')));
    await app.rest();
    expect(app.place, NamaaRoutes.onboarding);
    app.who.now(SignedIn(app.account));
    await app.rest();
    expect(app.place, NamaaRoutes.today);
    await app.close();
  });

  testWidgets('answers from elsewhere open the app at once, and what was '
      'written goes', (tester) async {
    final app = await _open(tester);
    await tester.enterText(find.byKey(const Key('field_first')), 'Mona');
    // Without a wait, so that the writing is still on its way.
    app.who.now(SignedIn(app.account));
    await app.rest();
    expect(app.place, NamaaRoutes.today);
    expect(await app.kept(), isNull);
    await app.close();
  });

  testWidgets('a choice under way does not bring the draft back', (
    tester,
  ) async {
    final app = await _open(
      tester,
      draft: _date.copyWith(step: OnboardingStep.gender),
    );
    await tester.tap(find.byKey(const Key('gender_male')));
    await tester.pump();
    app.who.now(SignedIn(app.account));
    await app.rest();
    expect(app.place, NamaaRoutes.today);
    expect(await app.kept(), isNull);
    await app.close();
  });

  testWidgets('Android back closes the app in the first step, and goes back '
      'elsewhere', (tester) async {
    var closed = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') closed++;
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final app = await _open(
      tester,
      platform: TargetPlatform.android,
      draft: _date.copyWith(step: OnboardingStep.gender),
    );
    await tester.binding.handlePopRoute();
    await app.rest();
    expect(closed, 0);
    expect((await app.kept())!.step, OnboardingStep.names);

    await tester.binding.handlePopRoute();
    await app.rest();
    expect(closed, 1);
    expect(app.place, NamaaRoutes.onboarding);
    await app.close();
  });

  testWidgets('the app speaks to a woman from its first frame', (tester) async {
    final account = _account();
    const about = AboutUser(gender: Gender.female);
    await account.settings.saveAbout(about);
    final who = TestAccount(SignedIn(account, about: about));
    await pumpApp(tester, account: who);
    final first = tester.element(find.byType(LaunchScreen));
    expect(first.read<NamaaVoice>().state, Gender.female);
    await tester.pump(const Duration(seconds: 5));
    await _close(tester, account);
  });
}
