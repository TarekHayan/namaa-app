import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/app/namaa_database.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft_store.dart';
import 'package:namaa/foundation/account/about_user.dart';
import 'package:namaa/foundation/account/account_settings.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/first_of.dart';
import 'package:namaa/foundation/sync/sync_cubit.dart';

import '../../support/account_device.dart';
import '../../support/notes_database.dart';
import '../../support/notes_database.drift.dart';
import '../../support/test_device.dart';
import '../../support/test_server.dart';

const _mine = AboutUser(
  firstName: 'Sara',
  familyName: 'Hassan',
  gender: Gender.female,
);

const _draft = OnboardingDraft(
  step: OnboardingStep.gender,
  firstName: 'Mona',
  familyName: 'Ali',
);

/// Lets the reading of the answers fail, while [on].
class _NoAnswers extends QueryInterceptor {
  bool on = true;

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    if (on &&
        statement.contains('account_settings') &&
        statement.contains(' IN ')) {
      throw StateError('no answers');
    }
    return super.runSelect(executor, statement, args);
  }
}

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

  OnboardingDraftStore drafts() => OnboardingDraftStore(device.opened);

  Future<AboutUser> about() => firstOf(device.opened.settings.about);

  /// Waits for the app to open to the account.
  Future<void> opens() async {
    if (device.account.state is SignedIn) return;
    await device.account.stream
        .firstWhere((state) => state is SignedIn)
        .timeout(
          const Duration(seconds: 20),
          onTimeout: () => fail('the account stays ${device.account.state}'),
        );
  }

  /// Another device of mine, which saves [answers] and sends them.
  Future<TestDevice> another([AboutUser? answers = _mine]) async {
    final other = TestDevice(server, me);
    await other.sync.run();
    if (answers != null) {
      await AccountSettingsStore(other.db, me).saveAbout(answers);
      await other.sync.run();
    }
    return other;
  }

  test('a new account is asked once its data is here', () async {
    await device.start();
    expect(await device.signIn(me), isNull);
    expect(device.account.state, isA<Onboarding>());
    expect(device.heard.errors, isEmpty);
    // Also when it is opened again.
    await device.start(offline: true);
    expect(device.account.state, isA<Onboarding>());
  });

  test('an account with the answers is not asked, on a second device after '
      'its data has arrived and not before', () async {
    final other = await another();
    await other.db.batch((batch) {
      batch.insertAll(other.db.notes, [
        for (var i = 0; i < 600; i++) NotesCompanion.insert(title: Value('$i')),
      ]);
    });
    await other.sync.run();
    device = AccountDevice(server, build: NotesDatabase.new);
    await device.start();
    final states = <AccountState>[];
    device.account.stream.listen(states.add);

    // The line is lost once the first page, with the answers, is here.
    device.line.onAnswer = () {
      if (device.line.calls.last == 'sync_pull') device.line.cut = true;
    };
    expect(await device.enter(me), isNull);
    final sync = device.waiting.sync;
    if (sync.state.stage != SyncStage.waiting) {
      await sync.stream.firstWhere((s) => s.stage == SyncStage.waiting);
    }
    expect(device.account.state, isA<GettingReady>());

    device.line
      ..onAnswer = null
      ..cut = false;
    await sync.tryNow();
    await opens();
    await pumpEventQueue();
    expect(states.whereType<Onboarding>(), isEmpty);
    expect((device.account.state as SignedIn).about, _mine);
    expect(device.heard.errors, isEmpty);
  });

  test('finishing without internet opens the app, and is sent later', () async {
    await device.start();
    await device.signIn(me);
    await device.opened.sync.tryNow();
    device.line.cut = true;

    await drafts().finish(_mine);
    await opens();
    await device.start(offline: true);
    expect(device.account.state, isA<SignedIn>());

    device.line.cut = false;
    await device.opened.sync.tryNow();
    final other = TestDevice(server, me);
    await other.sync.run();
    expect(await firstOf(AccountSettingsStore(other.db, me).about), _mine);
  });

  test(
    'two devices that both finished without internet end the same',
    () async {
      await device.start();
      await device.signIn(me);
      await device.opened.sync.tryNow();
      final other = await another(null);
      device.line.cut = true;

      await AccountSettingsStore(other.db, me).saveAbout(_mine);
      await drafts().finish(
        const AboutUser(
          firstName: 'Mona',
          familyName: 'Ali',
          gender: Gender.female,
        ),
      );
      await opens();

      await other.sync.run();
      device.line.cut = false;
      await device.opened.sync.tryNow();
      await other.sync.run();
      final here = await about();
      expect(here.onboarded, isTrue);
      expect(await firstOf(AccountSettingsStore(other.db, me).about), here);
      expect(device.account.state, isA<SignedIn>());
      expect(device.heard.errors, isEmpty);
    },
  );

  test('answers from another device in the middle open the app', () async {
    await device.start();
    await device.signIn(me);
    await drafts().write(_draft);
    await another(const AboutUser(firstName: 'Sara'));
    await device.opened.sync.tryNow();
    await pumpEventQueue();
    // Not all of them yet.
    expect(device.account.state, isA<Onboarding>());

    final account = device.opened;
    await another();
    await account.sync.tryNow();
    await opens();
    expect(device.opened, same(account));

    // Once open it stays so.
    await account.settings.saveAbout(const AboutUser());
    await pumpEventQueue();
    expect(device.account.state, isA<SignedIn>());
    expect(device.heard.errors, isEmpty);
  });

  test('closed and opened in the middle, what was written is there', () async {
    await device.start();
    await device.signIn(me);
    await drafts().write(_draft);
    await device.start(offline: true);
    expect(device.account.state, isA<Onboarding>());
    expect(await drafts().read(), _draft);
  });

  test('signing out in the middle and in again keeps what was written, and '
      'another account finds nothing', () async {
    final second = await server.account();
    await device.start();
    await device.signIn(me);
    await drafts().write(_draft);
    await device.account.signOut();
    expect(device.account.state, isA<SignedOut>());

    await device.signIn(second);
    expect(device.account.state, isA<Onboarding>());
    expect(await drafts().read(), isNull);
    await device.account.signOut();

    await device.signIn(me);
    expect(device.account.state, isA<Onboarding>());
    expect(await drafts().read(), _draft);
    expect(device.heard.errors, isEmpty);
  });

  test('the server ends the session in the middle: signing in again finds '
      'what was written', () async {
    await device.start();
    await device.signIn(me);
    await drafts().write(_draft);
    await server.forget(me);
    device.tellSessionEnded();
    await device.out();
    expect(
      device.account.state,
      const SignedOut(byServer: true, usedBefore: true),
    );

    await device.signIn(me);
    expect(device.account.state, isA<Onboarding>());
    expect(await drafts().read(), _draft);
  });

  test('the name from Google comes with the asking', () async {
    device.window = () async =>
        SigningIn.googleToken(SigningIn.email(me), fullName: 'sara hassan');
    await device.start();
    await device.account.signInWithGoogleInWindow();
    await device.ready();
    expect((device.account.state as Onboarding).googleName, 'sara hassan');
  });

  test('an account older than onboarding is asked', () async {
    final other = await another(null);
    await AccountSettingsStore(other.db, me).setLanguage('ar');
    await other.sync.run();
    await device.start();
    await device.signIn(me);
    await device.opened.sync.tryNow();
    expect(device.account.state, isA<Onboarding>());
  });

  test('a language chosen while asked is the one of the account', () async {
    await device.start();
    await device.signIn(me);
    await device.account.chooseLanguage('ar');
    expect(await device.opened.settings.language.first, 'ar');
    expect(device.settings.state.language, 'ar');
    expect(device.account.state, isA<Onboarding>());
  });

  test('answers that cannot be read fail as the rest of opening does', () async {
    final answers = _NoAnswers();
    final files = <NamaaDatabase>[];
    device = AccountDevice(
      server,
      build: (file) {
        final db = NamaaDatabase(file.interceptWith(answers));
        files.add(db);
        return db;
      },
    );
    // Before the device takes its folder away, which an open file holds.
    addTearDown(() async {
      await device.close();
      for (final db in files) {
        await db.close();
      }
    });
    await device.start();
    // While it gets ready, it goes on waiting, and the next round tries again.
    expect(await device.enter(me), isNull);
    await pumpEventQueue();
    await device.waiting.sync.tryNow();
    await pumpEventQueue();
    expect(device.account.state, isA<GettingReady>());
    expect(device.heard.errors, isNotEmpty);
    answers.on = false;
    await device.waiting.sync.tryNow();
    await device.ready();
    expect(device.account.state, isA<Onboarding>());

    // At the start of the app, the account does not open.
    answers.on = true;
    await device.start();
    expect(device.account.state, isA<AccountFailed>());
  });
}
