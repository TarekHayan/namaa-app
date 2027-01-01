import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:namaa/app/namaa_app.dart';
import 'package:namaa/app/navigation/namaa_router.dart';
import 'package:namaa/app/theme/identity_tokens.dart';
import 'package:namaa/foundation/account/about_user.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/account_settings.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/account/open_account.dart';
import 'package:namaa/foundation/account/sent_codes.dart';
import 'package:namaa/foundation/settings/device_settings.dart';
import 'package:namaa/foundation/settings/device_settings_cubit.dart';
import 'package:namaa/foundation/sync/sync_cubit.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'heard_errors.dart';
import 'test_senses.dart';

/// Who uses the app, as a test says it.
class TestAccount extends Cubit<AccountState> implements AccountCubit {
  TestAccount([super.state = const SignedOut()]);

  void now(AccountState state) => emit(state);

  /// What was told to the reporter of the app.
  final heard = HeardErrors();

  @override
  void report(Object error, StackTrace stack) => heard.report(error, stack);

  @override
  SentCodes codes = SentCodes();

  /// How often the account was signed out.
  int outs = 0;

  @override
  Future<void> signOut() async {
    outs++;
    now(const SignedOut(usedBefore: true));
  }

  /// Where the app of the test keeps the language it shows.
  DeviceSettingsCubit? settings;

  /// Each language that was chosen.
  final languages = <String>[];

  @override
  Future<void> chooseLanguage(String language) async {
    languages.add(language);
    await settings?.change((s) => s.copyWith(language: language));
  }

  /// What the next try to open it comes to.
  AccountState opensAs = const AccountFailed();

  @override
  Future<void> open() async => emit(opensAs);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// An account that is open in a test, without a file.
class SomeAccount extends Fake implements OpenAccount {
  int places = 0;

  @override
  final FakeSettings settings = FakeSettings();

  @override
  final FakeSync sync = FakeSync();

  @override
  void entered() => places++;

  @override
  void left() => places--;
}

/// The settings of [SomeAccount]: who the user is, as the test says it.
class FakeSettings extends Fake implements AccountSettingsStore {
  AboutUser _now = const AboutUser();
  final _changes = StreamController<AboutUser>.broadcast();

  bool get heard => _changes.hasListener;

  void says(AboutUser about) => _changes.add(_now = about);

  @override
  Stream<AboutUser> get about => Stream.multi((listener) {
    listener.add(_now);
    final changes = _changes.stream.listen(listener.add);
    listener.onCancel = changes.cancel;
  });
}

/// A synchronization that stands where the test says.
class FakeSync extends Cubit<SyncState> implements SyncCubit {
  FakeSync() : super((stage: SyncStage.working, unsent: 0));

  int tries = 0;

  void at(SyncStage stage) => _tell(stage, state.unsent);

  void left(int unsent) => _tell(state.stage, unsent);

  /// With something unsent it is never up to date, like the real one.
  void _tell(SyncStage stage, int unsent) => emit((
    stage: stage == SyncStage.upToDate && unsent > 0
        ? SyncStage.working
        : stage,
    unsent: unsent,
  ));

  @override
  Future<void> tryNow() async {
    tries++;
    at(SyncStage.working);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Settings that are saved for the time of one test. Welcome was passed, unless
/// the device [isNew].
DeviceSettingsCubit testSettings([
  DeviceSettings saved = const DeviceSettings(),
  bool isNew = false,
]) {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final settings = DeviceSettingsCubit(saved.copyWith(welcomePassed: !isNew));
  addTearDown(settings.close);
  return settings;
}

/// Starts the whole app, on its launch screen.
Future<GoRouter> pumpApp(
  WidgetTester tester, {
  TestAccount? account,
  DeviceSettingsCubit? settings,
  TestSenses? senses,
}) async {
  senses ?? TestSenses(tester);
  final who = account ?? TestAccount();
  final kept = settings ?? testSettings();
  who.settings = kept;
  final router = namaaRouter(who, kept);
  addTearDown(() async {
    router.dispose();
    await who.close();
  });
  await tester.pumpWidget(
    NamaaApp(router: router, settings: kept, account: who),
  );
  return router;
}

/// Lets the launch play to its end.
Future<void> finishLaunch(WidgetTester tester) async {
  await tester.pump(IdentityMotion.launchLead);
  await tester.pump(const Duration(milliseconds: 2500));
  await tester.pump(IdentityMotion.launchRest);
  // The plant of signing in never rests, so it is not waited for.
  for (var i = 0; i < 60; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

String placeOf(GoRouter router) => router.state.matchedLocation;
