import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show Response, get;
import 'package:http/testing.dart';
import 'package:namaa/app/namaa_database.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/account/google_window.dart';
import 'package:namaa/foundation/account/leaked_passwords.dart';
import 'package:namaa/foundation/account/open_account.dart';
import 'package:namaa/foundation/account/sent_codes.dart';
import 'package:namaa/foundation/account/server_session.dart';
import 'package:namaa/foundation/account/sign_in_problem.dart';
import 'package:namaa/foundation/database/account_files.dart';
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

  /// The passwords that the list of leaked passwords knows.
  final leaked = <String>{};

  /// What the browser of the device does with a page. It follows it, all the
  /// way back to the app.
  Future<bool> Function(Uri page) browser = (page) async {
    await get(page);
    return true;
  };

  /// The pages that the browser was asked to open.
  final pages = <Uri>[];

  /// What the device takes for now, when it counts the wait for a code.
  DateTime now = DateTime(2030);

  /// What Google's window gives. Closed by the person until a test says other.
  AskGoogle window = () async => null;

  /// How often the window was asked to open.
  int windows = 0;

  late TestLine line;
  late DeviceSettingsCubit settings;
  late ServerSession session;
  AccountCubit? _account;

  AccountCubit get account => _account!;

  /// The account with its data, whether or not it was asked who the user is.
  OpenAccount get opened => switch (account.state) {
    AccountWithData(:final account) => account,
    final other => throw StateError('not open: $other'),
  };
  OpenAccount get waiting => (account.state as GettingReady).account;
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
      leaked: LeakedPasswords(line: _leakedList()),
      codes: SentCodes(now: () => now),
      openBrowser: (page) {
        pages.add(page);
        return browser(page);
      },
      askGoogle: () {
        windows++;
        return window();
      },
    );
    await account.open();
  }

  /// Stands in for the public list, so that no test asks the internet.
  MockClient _leakedList() => MockClient((request) async {
    final asked = request.url.pathSegments.last;
    final rows = [
      for (final password in leaked)
        '${sha1.convert(utf8.encode(password))}'.toUpperCase(),
    ].where((hash) => hash.startsWith(asked));
    return Response(
      [for (final hash in rows) '${hash.substring(5)}:7'].join('\r\n'),
      200,
    );
  });

  /// The server's word on the channel of the account that a session ended, as
  /// its trigger sends it.
  void tellSessionEnded() => Supabase.instance.client
      .getChannels()
      .single
      .trigger('broadcast', {'event': 'session_ended', 'payload': {}});

  /// Waits until the account has closed.
  Future<void> out() async {
    if (account.state is! SignedOut) {
      await account.stream
          .firstWhere((state) => state is SignedOut)
          .timeout(
            const Duration(seconds: 20),
            onTimeout: () => fail('the account stays ${account.state}'),
          );
    }
    // Waits for its file to close: signing out again only takes its turn.
    await account.signOut();
  }

  Future<void> close() async {
    if (_account == null) return;
    // An account that is closing by itself ends first: this only takes its turn.
    if (account.state is SignedOut) await account.signOut();
    if (account.state case AccountHere(:final account)) {
      await account.close();
    }
    await account.close();
    await settings.close();
    await session.start();
    await Supabase.instance.dispose();
    _account = null;
  }

  /// Signs in and waits until the account is open with its data.
  Future<SignInProblem?> signIn(String account, {String? password}) async {
    final problem = await enter(account, password: password);
    if (problem == null) await ready();
    return problem;
  }

  /// Signs in, and leaves the data to arrive.
  Future<SignInProblem?> enter(String account, {String? password}) =>
      this.account.signIn(
        email: SigningIn.email(account),
        password: password ?? SigningIn.password,
      );

  /// Waits until the data of the account is here.
  Future<void> ready() async {
    bool arrived(AccountState state) => state is AccountWithData;
    if (arrived(account.state)) return;
    await account.stream
        .firstWhere(arrived)
        .timeout(
          const Duration(seconds: 20),
          onTimeout: () => fail('the account stays ${account.state}'),
        );
  }
}
