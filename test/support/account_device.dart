import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/app/namaa_database.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/account/open_account.dart';
import 'package:namaa/foundation/account/server_session.dart';
import 'package:namaa/foundation/database/account_files.dart';
import 'package:namaa/foundation/failure.dart';
import 'package:namaa/foundation/settings/device_settings_cubit.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import 'heard_errors.dart';
import 'memory_secrets.dart';
import 'test_device.dart';
import 'test_server.dart';

/// A device with the real files, settings, session and synchronization, which
/// a test can close and start again. One at a time: the session is the only one
/// of its kind in a running app.
class AccountDevice {
  AccountDevice(this._server, {this._build = NamaaDatabase.new}) {
    TestWidgetsFlutterBinding.ensureInitialized();
    // The binding would answer every request by itself.
    HttpOverrides.global = null;
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() async {
      await close();
      await folder.delete(recursive: true);
    });
  }

  final LocalServer _server;
  final BuildDatabase _build;
  final folder = Directory.systemTemp.createTempSync('namaa_device_');
  final secrets = MemorySecrets();
  final heard = HeardErrors();

  late TestLine line;
  late DeviceSettingsCubit settings;
  late ServerSession session;
  AccountCubit? _account;

  AccountCubit get account => _account!;
  OpenAccount get opened => (account.state as SignedIn).account;
  NamaaDatabase get db => opened.db as NamaaDatabase;

  /// Starts the app, [offline] from its first moment on or not.
  Future<void> start({bool offline = false}) async {
    await close();
    line = TestLine()..cut = offline;
    settings = await DeviceSettingsCubit.load(heard);
    session = ServerSession(_server.environment, secrets, heard, line: line);
    _account = AccountCubit(
      settings: settings,
      session: session,
      files: AccountFiles(() async => folder, secrets, heard),
      build: _build,
      reporter: heard,
    );
    await account.open();
  }

  Future<void> close() async {
    if (_account == null) return;
    if (account.state case SignedIn(:final account)) await account.close();
    await account.close();
    await settings.close();
    await session.start();
    await Supabase.instance.dispose();
    _account = null;
  }

  Future<Failure?> signIn(String account, {String? password}) =>
      this.account.signIn(
        email: SigningIn.email(account),
        password: password ?? SigningIn.password,
      );
}
