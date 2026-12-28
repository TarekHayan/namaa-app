import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:namaa/foundation/account/account_settings.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/failure.dart';
import 'package:namaa/foundation/sync/sync_cubit.dart';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthClientOptions, SupabaseClient;
import 'package:uuid/uuid.dart';

import '../../support/account_device.dart';
import '../../support/notes_database.dart';
import '../../support/notes_database.drift.dart';
import '../../support/test_device.dart';
import '../../support/test_server.dart';

void main() {
  late LocalServer server;
  late AccountDevice device;
  late String me;

  setUpAll(() async => server = await LocalServer.start());
  tearDownAll(() => server.stop());
  setUp(() async {
    me = await server.account();
    device = AccountDevice(server);
  });

  test('a new device has nobody signed in', () async {
    await device.start();
    expect(device.account.state, isA<SignedOut>());
    expect(device.heard.errors, isEmpty);
  });

  test('signing in opens the account, here and after a restart', () async {
    await device.start();
    expect(await device.signIn(me), isNull);
    expect(device.opened.id, me);
    await device.opened.settings.setLanguage('en');

    await device.start(offline: true);
    expect(device.opened.id, me);
    expect(await device.opened.settings.language.first, 'en');
    expect(device.heard.errors, isEmpty);
  });

  test('signing in says why it did not work', () async {
    await device.start();
    expect(await device.signIn(me, password: 'wrong'), Failure.notAllowed);
    device.line.cut = true;
    expect(await device.signIn(me), Failure.offline);
    expect(device.account.state, isA<SignedOut>());
    expect(device.heard.errors, isEmpty);
  });

  test('two presses open the account once', () async {
    await device.start();
    final answers = await Future.wait([device.signIn(me), device.signIn(me)]);
    expect(answers, [null, null]);
    expect(await device.opened.settings.language.first, isNull);
    expect(device.heard.errors, isEmpty);
  });

  test('what was not sent before signing out goes out later', () async {
    await device.start();
    await device.signIn(me);
    await device.opened.sync.now();
    device.line.cut = true;
    await device.opened.settings.setLanguage('en');
    await device.account.signOut();
    expect(device.account.state, isA<SignedOut>());
    expect(device.settings.state.accountId, isNull);
    expect(device.session.accountId, isNull);

    await device.start();
    expect(device.account.state, isA<SignedOut>());
    await device.signIn(me);
    await device.opened.sync.now();
    expect(await server.admin(languageOf(me)), [
      {'language': 'en'},
    ]);
  });

  test('the other account of the same device sees nothing', () async {
    final other = await server.account();
    await device.start();
    await device.signIn(me);
    await device.opened.settings.setLanguage('en');
    final mine = device.db;

    // Without signing out first, as after a session that has ended.
    expect(await device.signIn(other), isNull);
    expect(device.opened.id, other);
    expect(await device.opened.settings.language.first, isNull);
    expect(device.settings.state.language, isNull);
    await expectLater(
      mine.customSelect('select 1').get(),
      throwsA(isA<StateError>()),
    );

    await device.account.signOut();
    await device.signIn(me);
    expect(await device.opened.settings.language.first, 'en');
  });

  test('another account that signs in during a round takes nothing', () async {
    final other = await server.account();
    final device = AccountDevice(server, build: NotesDatabase.new);
    await device.start();
    await device.signIn(me);
    await device.opened.sync.now();
    final db = device.opened.db as NotesDatabase;
    final shared = const Uuid().v4();
    await db
        .into(db.notes)
        .insert(
          NotesCompanion.insert(
            title: const Value('mine'),
            scopeId: Value(shared),
          ),
        );
    // The moment before the first account is closed.
    device.line.meanwhile = () => device.session.signIn(
      email: SigningIn.email(other),
      password: SigningIn.password,
    );
    await device.opened.sync.now();
    expect(device.session.accountId, other);
    expect((await db.select(db.notes).getSingle()).title, 'mine');
    final scopes = await db.select(db.syncScopes).get();
    expect(scopes.map((s) => s.id), contains(shared));
    expect(scopes.map((s) => s.id), isNot(contains(other)));
  });

  test('the language of the account is the language of the app', () async {
    await device.start();
    await device.signIn(me);
    await device.opened.settings.setLanguage('en');
    await device.settings.stream.firstWhere((s) => s.language == 'en');

    await device.account.signOut();
    expect(device.settings.state.language, isNull);
  });

  test('the language of the other device comes, its theme does not', () async {
    final other = TestDevice(server, me);
    await AccountSettingsStore(other.db, me).setLanguage('ar');
    await other.sync.run();

    await device.start();
    await device.settings.change((s) => s.copyWith(theme: ThemeMode.dark));
    await device.signIn(me);
    await device.opened.sync.now();
    await device.settings.stream.firstWhere((s) => s.language == 'ar');
    await device.opened.settings.setLanguage('en');
    await device.opened.sync.now();
    await other.sync.run();
    expect(await AccountSettingsStore(other.db, me).language.first, 'en');
    expect(device.settings.state.theme, ThemeMode.dark);
    expect(
      await server.admin(
        'select kind, data from public.records '
        "where scope_id = '$me'",
      ),
      [
        {
          'kind': 'account_settings',
          'data': {'value': 'en', 'deleted': 0},
        },
      ],
    );
  });

  test('signing out ends the session of this device only', () async {
    await device.start();
    await device.signIn(me);
    final before = await server.sessionsOf(me);
    final other = SupabaseClient(
      server.environment.serverUrl,
      server.environment.serverKey,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    addTearDown(other.dispose);
    await other.auth.signInWithPassword(
      email: SigningIn.email(me),
      password: SigningIn.password,
    );
    expect(await server.sessionsOf(me), before + 1);
    await device.account.signOut();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(await server.sessionsOf(me), before);
    await other.auth.refreshSession();
  });

  test('an account that the server forgot stays open', () async {
    await device.start();
    await device.signIn(me);
    await device.opened.sync.now();
    await server.forget(me);
    await expectLater(device.session.renew(), throwsA(anything));
    await pumpEventQueue();
    expect(device.opened.sync.state.stage, SyncStage.signInAgain);

    await device.start();
    expect(device.opened.id, me);
    expect(device.opened.sync.state.stage, SyncStage.signInAgain);
    await device.opened.settings.setLanguage('en');
    final db = device.db;

    expect(await device.signIn(me), isNull);
    expect(device.db, same(db));
    await device.opened.sync.now();
    expect(device.opened.sync.state, (stage: SyncStage.upToDate, unsent: 0));
    expect(device.heard.errors, isEmpty);
  });

  test('a file that does not open now can be tried again', () async {
    await device.start();
    await device.signIn(me);
    await device.opened.settings.setLanguage('en');
    await device.close();

    // A folder cannot be opened as a file.
    final file = File(p.join(device.folder.path, '$me.db'));
    final aside = file.renameSync('${file.path}.aside');
    final wall = Directory(file.path)..createSync();
    await device.start();
    expect(device.account.state, isA<AccountFailed>());
    expect(device.heard.errors, hasLength(1));

    wall.deleteSync();
    aside.renameSync(file.path);
    await device.account.open();
    expect(await device.opened.settings.language.first, 'en');
  });

  test('a session without an account is dropped', () async {
    await device.start();
    await device.session.signIn(
      email: SigningIn.email(me),
      password: SigningIn.password,
    );
    await pumpEventQueue();
    expect(device.secrets.kept.keys, contains('session'));

    // The app was closed before the account opened.
    await device.start();
    await pumpEventQueue();
    expect(device.account.state, isA<SignedOut>());
    expect(device.session.accountId, isNull);
    expect(device.secrets.kept.keys, isNot(contains('session')));
  });

  test('the file closes after its places, with what they wrote', () async {
    await device.start();
    await device.signIn(me);
    final account = device.opened..entered();
    final db = device.db;
    var closed = false;
    unawaited(device.account.signOut().then((_) => closed = true));
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(device.account.state, isA<SignedOut>());
    expect(closed, isFalse);

    final last = db.transaction(() async {
      await account.settings.setLanguage('ar');
      await db.customSelect('select 1').get();
      await account.settings.setLanguage('en');
    });
    account.left();
    await last;
    await pumpEventQueue();
    await device.signIn(me);
    expect(await device.opened.settings.language.first, 'en');
  });
}

String languageOf(String account) =>
    "select data ->> 'value' as language from public.records "
    "where scope_id = '$account' and kind = 'account_settings'";
