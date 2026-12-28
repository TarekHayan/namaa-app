import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:namaa/app/namaa_app.dart';
import 'package:namaa/app/navigation/namaa_router.dart';
import 'package:namaa/app/theme/identity_tokens.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/account/open_account.dart';
import 'package:namaa/foundation/settings/device_settings.dart';
import 'package:namaa/foundation/settings/device_settings_cubit.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'test_senses.dart';

/// Who uses the app, as a test says it.
class TestAccount extends Cubit<AccountState> implements AccountCubit {
  TestAccount([super.state = const SignedOut()]);

  void now(AccountState state) => emit(state);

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
  void entered() => places++;

  @override
  void left() => places--;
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
  await tester.pumpAndSettle();
}

String placeOf(GoRouter router) => router.state.matchedLocation;
