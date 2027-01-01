import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/foundation/account/account_settings.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/sync/sync_cubit.dart';
import 'package:path/path.dart' as p;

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
    device = AccountDevice(server, build: NotesDatabase.new);
  });

  /// Cuts the line right after the server has answered to [call].
  void cutAfter(String call) => device.line.onAnswer = () {
    if (device.line.calls.last == call) device.line.cut = true;
  };

  void mend() {
    device.line
      ..onAnswer = null
      ..refuse = null
      ..cut = false;
  }

  Future<void> reaches(SyncStage stage) async {
    final sync = device.waiting.sync;
    if (sync.state.stage == stage) return;
    await sync.stream
        .firstWhere((state) => state.stage == stage)
        .timeout(
          const Duration(seconds: 20),
          onTimeout: () => fail('it stays at ${sync.state}, not $stage'),
        );
  }

  /// Signs in, and the line is lost before any data has arrived.
  Future<void> enterAndLose([String? account]) async {
    cutAfter('token');
    expect(await device.enter(account ?? me), isNull);
    await reaches(SyncStage.waiting);
  }

  Future<int> notes() async {
    final db = device.waiting.db as NotesDatabase;
    return (await db.select(db.notes).get()).length;
  }

  /// What another device of mine has put on the server, the language first.
  Future<void> onServer({String? language, int records = 0}) async {
    final other = TestDevice(server, me);
    if (language != null) {
      await AccountSettingsStore(other.db, me).setLanguage(language);
      await other.sync.run();
    }
    await other.db.batch((batch) {
      batch.insertAll(other.db.notes, [
        for (var i = 0; i < records; i++)
          NotesCompanion.insert(title: Value('$i')),
      ]);
    });
    await other.sync.run();
  }

  Future<String?> accountLanguage() => device.opened.settings.language.first;

  Future<List<Map<String, dynamic>>> serverLanguage() => server.admin(
    "select data ->> 'value' as language from public.records "
    "where scope_id = '$me' and kind = 'account_settings'",
  );

  test('not open until everything has arrived, however the line is', () async {
    await onServer(records: 1100);
    await device.start();
    await enterAndLose();
    expect(await notes(), 0);

    for (final arrived in [500, 1000]) {
      // Also closed in between, and opened without internet.
      await device.start(offline: true);
      expect(device.account.state, isA<GettingReady>());
      mend();
      cutAfter('sync_pull');
      await device.waiting.sync.tryNow();
      expect(device.account.state, isA<GettingReady>());
      expect(await notes(), arrived);
    }

    // The last page arrives and its answer is lost.
    mend();
    device.line.loseAnswer = true;
    await device.waiting.sync.tryNow();
    expect(device.account.state, isA<GettingReady>());

    // By itself.
    await device.ready();
    final db = device.opened.db as NotesDatabase;
    expect(await db.select(db.notes).get(), hasLength(1100));

    await device.start(offline: true);
    expect(device.account.state, isA<Onboarding>());
    expect(device.heard.errors, isEmpty);
  });

  test('signing out while getting ready, then in again', () async {
    await device.start();
    await enterAndLose();
    await device.account.signOut();
    expect(device.account.state, isA<SignedOut>());
    expect(device.settings.state.accountId, isNull);
    expect(device.session.accountId, isNull);

    mend();
    expect(await device.signIn(me), isNull);
    expect(device.opened.id, me);
    expect(device.heard.errors, isEmpty);
  });

  test('another account can sign in while one is getting ready', () async {
    final other = await server.account();
    await device.start();
    await enterAndLose();
    final mine = device.waiting.db;

    mend();
    await enterAndLose(other);
    expect(device.waiting.id, other);
    await expectLater(
      mine.customSelect('select 1').get(),
      throwsA(isA<StateError>()),
    );
    mend();
    await device.ready();
    expect(device.opened.id, other);
    expect(device.heard.errors, isEmpty);
  });

  test('signing in again to the same account keeps it', () async {
    await device.start();
    await enterAndLose();
    final account = device.waiting;
    mend();
    expect(await device.signIn(me), isNull);
    expect(device.opened, same(account));
  });

  test('a second sign-in opens at once, also without the data', () async {
    await device.start();
    await device.signIn(me);
    await device.account.signOut();
    cutAfter('token');
    expect(await device.enter(me), isNull);
    expect(device.account.state, isA<Onboarding>());
  });

  test('a damaged file waits for its data again', () async {
    await device.start();
    await device.signIn(me);
    await device.close();
    File(p.join(device.folder.path, '$me.db'))
        .writeAsBytesSync(List.filled(8192, 7));

    await device.start(offline: true);
    expect(device.account.state, isA<GettingReady>());
    mend();
    await device.ready();
  });

  for (final (name, saved, chosen, expected) in [
    ('the account has one, the device chose another', 'ar', 'en', 'ar'),
    ('the account has one, the device chose none', 'ar', null, 'ar'),
    ('the account has none, the device chose one', null, 'en', 'en'),
    ('the account has none, nor has the device', null, null, null),
  ]) {
    test('language: $name', () async {
      // More than a page, so that the language is here before the rest.
      await onServer(language: saved, records: 600);
      await device.start();
      await device.settings.change((s) => s.copyWith(language: chosen));
      final shown = <String?>[];
      device.settings.stream.listen((s) => shown.add(s.language));
      await enterAndLose();
      mend();
      cutAfter('sync_pull');
      await device.waiting.sync.tryNow();
      expect(await notes(), greaterThan(0));
      expect(await device.waiting.settings.language.first, saved);
      expect(device.account.state, isA<GettingReady>());
      expect(device.settings.state.language, chosen);

      mend();
      await device.ready();
      // Before anything else happens.
      expect(device.settings.state.language, expected);
      await device.opened.sync.tryNow();
      expect(await accountLanguage(), expected);
      expect(
        await serverLanguage(),
        expected == null
            ? isEmpty
            : [
                {'language': expected},
              ],
      );
      await pumpEventQueue();
      expect(shown.toSet().difference({chosen, expected}), isEmpty);

      await device.account.signOut();
      expect(device.settings.state.language, expected);
      expect(device.heard.errors, isEmpty);
    });
  }

  for (final closed in [false, true]) {
    final between = closed ? ', also closed in between' : '';
    test('a language chosen while getting ready stays$between', () async {
      await onServer(language: 'ar', records: 600);
      await device.start();
      await enterAndLose();
      await device.account.chooseLanguage('en');
      expect(device.settings.state.language, 'en');
      if (closed) {
        await device.start(offline: true);
        expect(device.account.state, isA<GettingReady>());
      }

      mend();
      await device.ready();
      expect(device.settings.state.language, 'en');
      await device.opened.sync.tryNow();
      expect(await accountLanguage(), 'en');
      expect(await serverLanguage(), [
        {'language': 'en'},
      ]);
      expect(device.settings.state.language, 'en');
      expect(device.heard.errors, isEmpty);
    });
  }

  test('what is chosen as the data ends to arrive is not waited for', () async {
    await device.start();
    await enterAndLose();
    mend();
    device.line.meanwhile = () async {
      await device.account.chooseLanguage('en');
      await pumpEventQueue();
    };
    // Nothing more can be sent.
    cutAfter('sync_pull');
    await device.waiting.sync.tryNow();
    await device.ready();
    expect(device.opened.sync.state.unsent, 1);
    expect(device.settings.state.language, 'en');
  });

  test('no internet is told from a server that fails', () async {
    await device.start();
    device.line.onAnswer = () {
      if (device.line.calls.last == 'token') device.line.refuse = '22P02';
    };
    expect(await device.enter(me), isNull);
    await reaches(SyncStage.failing);
    device.line.cut = true;
    await device.waiting.sync.tryNow();
    expect(device.waiting.sync.state.stage, SyncStage.waiting);
    mend();
    await device.ready();
  });

  Future<void> closedAndSilent({required String? language}) async {
    await device.account.signOut();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(device.account.state, isA<SignedOut>());
    expect(device.settings.state.accountId, isNull);
    expect(device.settings.state.language, language);
    expect(device.heard.errors, isEmpty);
  }

  test('signing out as the data ends to arrive', () async {
    await onServer(language: 'ar');
    await device.start();
    await enterAndLose();
    mend();
    Future<void>? out;
    device.line.onAnswer = () {
      if (device.line.calls.last == 'sync_pull') {
        out ??= device.account.signOut();
      }
    };
    unawaited(device.waiting.sync.tryNow());
    while (out == null) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    await out;
    // The account never opened, so its language was never shown.
    await closedAndSilent(language: null);
  });

  test('signing out as the account opens', () async {
    await onServer(language: 'ar');
    await device.start();
    await enterAndLose();
    mend();
    final out = Completer<void>();
    device.waiting.sync.stream
        .firstWhere((state) => state.stage == SyncStage.upToDate)
        .then((_) => out.complete(device.account.signOut()));
    unawaited(device.waiting.sync.tryNow());
    await out.future;
    // It opened first, with its language.
    await closedAndSilent(language: 'ar');
  });
}
