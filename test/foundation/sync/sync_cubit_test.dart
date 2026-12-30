import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:namaa/foundation/sync/sync_cubit.dart';
import 'package:namaa/foundation/sync/sync_server.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../support/notes_database.drift.dart';
import '../../support/test_device.dart';
import '../../support/test_server.dart';

/// The real server, whose news a test tells itself.
class _Server extends SyncServer {
  _Server(super.client, super.accountId);

  final told = StreamController<ServerNews>.broadcast();
  int listeners = 0;

  @override
  Stream<ServerNews> news() {
    late final StreamController<ServerNews> news;
    news = StreamController(
      onListen: () {
        listeners++;
        told.stream.listen(news.add);
      },
      onCancel: () => listeners--,
    );
    return news.stream;
  }
}

class _Session implements SyncSession {
  _Session(this._accountId);

  String? _accountId;
  final _changes = StreamController<void>.broadcast();
  int renewals = 0;
  Future<void> Function()? onRenew;

  @override
  String? get accountId => _accountId;

  set accountId(String? id) {
    _accountId = id;
    _changes.add(null);
  }

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<void> end() async => accountId = null;

  @override
  Future<void> renew() async {
    renewals++;
    await onRenew?.call();
  }
}

/// A device that synchronizes by itself, quickly.
class _Device extends TestDevice {
  _Device(super.server, super.account)
    : session = _Session(account),
      server = _Server(server.client(account), account);

  final _Session session;
  final _Server server;
  SyncCubit? cubit;

  static const _wait = Duration(milliseconds: 60);

  void start({Duration longest = const Duration(milliseconds: 240)}) {
    cubit = SyncCubit(
      synchronizer: sync,
      server: server,
      session: session,
      reporter: heard,
      pace: SyncPace(afterEdit: _wait, afterFailure: _wait, longest: longest),
    );
    addTearDown(cubit!.close);
  }

  /// Starts, hears the server, and comes to rest.
  Future<void> startAndHear() async {
    start(longest: const Duration(minutes: 1));
    await pumpEventQueue();
    server.told.add(const Connected());
    await reaches(SyncStage.upToDate);
    await Future<void>.delayed(const Duration(milliseconds: 150));
  }

  Future<void> reaches(SyncStage stage, {int unsent = 0}) async {
    final wanted = (stage: stage, unsent: unsent);
    if (cubit!.state == wanted) return;
    await cubit!.stream
        .firstWhere((state) => state == wanted)
        .timeout(
          const Duration(seconds: 10),
          onTimeout: () => fail('it stays at ${cubit!.state}, not $wanted'),
        );
  }

  int count(String call) => line.calls.where((c) => c == call).length;
}

void main() {
  late LocalServer server;
  late String me;
  late _Device device;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // The binding would answer every request by itself.
    HttpOverrides.global = null;
    server = await LocalServer.start();
  });
  tearDownAll(() => server.stop());
  setUp(() async {
    me = await server.account();
    device = _Device(server, me);
  });

  Future<void> wait(int milliseconds) =>
      Future.delayed(Duration(milliseconds: milliseconds));

  test('told that a session ended, it asks at once and no more', () async {
    await device.startAndHear();
    final before = device.count('sync_pull');
    device.server.told.add(const SessionEnded());
    await wait(150);
    expect(device.count('sync_pull'), before + 1);
    expect(device.session.accountId, me);
    expect(device.cubit!.state.stage, SyncStage.upToDate);
  });

  test('the refusal of an ended session forgets it', () async {
    await device.startAndHear();
    device.line.strange = (_) =>
        http.Response('{"code":"PT401","message":"session_ended"}', 401);
    await device.cubit!.tryNow();
    await pumpEventQueue();
    expect(device.session.accountId, isNull);
    expect(device.session.renewals, 0);
    expect(device.heard.errors, isEmpty);
  });

  test('the start sends what waits and reads what is new', () async {
    final other = TestDevice(server, me);
    await other.add('from the other');
    await other.sync.run();
    await device.add('from here');
    device.start();
    await device.reaches(SyncStage.upToDate);
    expect(await device.titles(), ['from here', 'from the other']);
    await other.sync.run();
    expect(await other.titles(), ['from here', 'from the other']);
  });

  test('an edit goes out by itself, and a word goes out at once', () async {
    await device.startAndHear();
    final before = device.count('sync_push');
    final note = await device.add('b');
    for (final title in ['br', 'bre', 'brea', 'bread']) {
      await device.edit(note, NotesCompanion(title: Value(title)));
    }
    await wait(300);
    expect(device.count('sync_push'), before + 1);
    expect(device.cubit!.state.unsent, 0);
    final other = TestDevice(server, me);
    await other.sync.run();
    expect(await other.titles(), ['bread']);
  });

  test('news from the server is read at once, its own is not', () async {
    await device.add('from here');
    await device.startAndHear();
    final version = await server.admin(
      "select version from public.scopes where id = '$me'",
    );
    final before = device.count('sync_pull');
    device.server.told.add(ScopeChanged(me, version.single['version'] as int));
    await wait(150);
    expect(device.count('sync_pull'), before);

    final other = TestDevice(server, me);
    await other.sync.run();
    await other.add('from the other');
    await other.sync.run();
    device.server.told.add(ScopeChanged(me, 1000));
    await wait(200);
    expect(await device.titles(), ['from here', 'from the other']);
  });

  test('news that arrives during a round is not forgotten', () async {
    await device.add('from here');
    await device.startAndHear();
    final other = TestDevice(server, me);
    await other.sync.run();
    await other.add('meanwhile');
    device.line.meanwhile = () async {
      await other.sync.run();
      // The second overtook the first.
      device.server.told
        ..add(ScopeChanged(me, 1000))
        ..add(ScopeChanged(me, 1));
      await pumpEventQueue();
    };
    await device.cubit!.tryNow();
    expect(await device.titles(), ['from here']);
    await wait(200);
    expect(await device.titles(), ['from here', 'meanwhile']);
  });

  test('a scope that comes is read at once', () async {
    await device.startAndHear();
    final friend = await server.account();
    final theirs = TestDevice(server, friend);
    final scope = const Uuid().v4();
    await theirs.add('shared', scope: scope);
    await theirs.sync.run();
    await server.addMember(scope, me);
    device.server.told.add(ScopeChanged(scope, null));
    await wait(200);
    expect(await device.titles(), ['shared']);

    await server.removeMember(scope, me);
    device.server.told.add(ScopeChanged(scope, null));
    await wait(200);
    expect(await device.titles(), isEmpty);
  });

  test('an idle app that hears the server does no work', () async {
    device.start();
    await pumpEventQueue();
    device.server.told.add(const Connected());
    await device.add('bread');
    await device.reaches(SyncStage.upToDate);
    await wait(200);
    final before = device.line.calls.length;
    await wait(700);
    expect(device.line.calls.length, before);

    // Without hearing it, the app looks every now and then.
    device.server.told.add(const Disconnected());
    await wait(700);
    expect(device.line.calls.length, greaterThan(before + 1));
  });

  test('without internet it waits longer and longer, then goes on', () async {
    final tries = <Duration>[];
    final time = Stopwatch()..start();
    device.line
      ..cut = true
      ..onTry = () => tries.add(time.elapsed);
    device.start(longest: const Duration(seconds: 1));
    await device.add('bread');
    await device.reaches(SyncStage.waiting, unsent: 1);
    final stages = <SyncStage>[];
    device.cubit!.stream.listen((state) => stages.add(state.stage));
    await wait(900);
    expect(tries.length, inInclusiveRange(3, 7));
    expect(
      tries.last - tries[tries.length - 2],
      greaterThan(const Duration(milliseconds: 150)),
    );
    expect(device.cubit!.state, (stage: SyncStage.waiting, unsent: 1));
    expect(stages, isNot(contains(SyncStage.working)));

    device.line.cut = false;
    await device.reaches(SyncStage.upToDate);
    expect(device.heard.errors, isEmpty);
  });

  test('a user who does not want to wait does not have to', () async {
    device.line.cut = true;
    device.start(longest: const Duration(minutes: 1));
    await device.reaches(SyncStage.waiting);
    device.line.cut = false;
    await device.cubit!.tryNow();
    expect(device.cubit!.state.stage, SyncStage.upToDate);
  });

  test('coming back to the app reads what is new', () async {
    await device.startAndHear();
    final other = TestDevice(server, me);
    await other.add('meanwhile');
    await other.sync.run();
    final binding = TestWidgetsFlutterBinding.instance;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      binding.handleAppLifecycleStateChanged(state);
    }
    await wait(200);
    expect(await device.titles(), ['meanwhile']);
  });

  test('without a session the app goes on, and nothing is asked', () async {
    device.session.accountId = null;
    device.start();
    await device.add('bread');
    await device.reaches(SyncStage.signInAgain, unsent: 1);
    await wait(300);
    expect(device.line.calls, isEmpty);
    expect(device.server.listeners, 0);

    // Somebody else is not the account.
    device.session.accountId = await server.account();
    await wait(200);
    expect(device.line.calls, isEmpty);

    device.session.accountId = me;
    await device.reaches(SyncStage.upToDate);
    expect(device.server.listeners, 1);

    device.session.accountId = null;
    await device.reaches(SyncStage.signInAgain);
    expect(device.server.listeners, 0);
  });

  test('a session that the server calls old is renewed', () async {
    device.line.refuse = 'PGRST303';
    device.session.onRenew = () async => device.line.refuse = null;
    final stages = <SyncStage>[];
    device.start();
    device.cubit!.stream.listen((state) => stages.add(state.stage));
    await device.add('bread');
    await device.reaches(SyncStage.upToDate);
    expect(device.session.renewals, 1);
    expect(stages, isNot(contains(SyncStage.waiting)));
    expect(device.heard.errors, isEmpty);
  });

  test('a renewal that does not help is not repeated', () async {
    device.line.refuse = 'PGRST303';
    device.start();
    await device.reaches(SyncStage.failing);
    await wait(500);
    expect(device.session.renewals, 1);
    expect(device.heard.errors, hasLength(1));

    device.line.refuse = null;
    await device.reaches(SyncStage.upToDate);
  });

  test('without internet a renewal is tried again', () async {
    device.line.refuse = 'PGRST303';
    device.session.onRenew = () async => device.session.renewals < 3
        ? throw AuthRetryableFetchException()
        : null;
    device.start();
    await device.reaches(SyncStage.waiting);
    await wait(500);
    expect(device.session.renewals, 3);
  });

  test('a mistake of ours is reported once and tried again', () async {
    device.line.refuse = '22P02';
    device.start();
    await device.reaches(SyncStage.failing);
    await wait(500);
    expect(device.heard.errors, [isA<PostgrestException>()]);
    device.line.refuse = null;
    await device.reaches(SyncStage.upToDate);
  });

  test('a server that cannot be reached is told from one that fails', () async {
    device.line.refuse = '22P02';
    device.start();
    await device.reaches(SyncStage.failing);
    final stages = <SyncStage>[];
    device.cubit!.stream.listen((state) => stages.add(state.stage));
    await wait(300);
    expect(stages, isNot(contains(SyncStage.working)));

    device.line.cut = true;
    await device.reaches(SyncStage.waiting);
    device.line
      ..cut = false
      ..refuse = null;
    await device.reaches(SyncStage.upToDate);
  });

  test('what was refused is tried again at the next start', () async {
    await device.add('bread');
    await device.db.customStatement("update outbox set refused = 'too_large'");
    device.start();
    await device.reaches(SyncStage.upToDate);
    expect(await device.unsent(), 0);
  });

  test('what is refused counts as unsent and does not go round', () async {
    await device.startAndHear();
    await device.add('b' * 70000);
    await device.reaches(SyncStage.refused, unsent: 1);
    await wait(150);
    final before = device.line.calls.length;
    await wait(400);
    expect(device.line.calls.length, before);
    expect(device.cubit!.state, (stage: SyncStage.refused, unsent: 1));

    // Beside it, the others go out.
    final stages = <SyncState>[];
    device.cubit!.stream.listen(stages.add);
    await device.add('bread');
    await device.reaches(SyncStage.working, unsent: 2);
    await device.reaches(SyncStage.refused, unsent: 1);
    expect(stages.map((s) => s.stage), isNot(contains(SyncStage.upToDate)));

    // Another round does not send it, and says nothing new.
    stages.clear();
    await device.cubit!.tryNow();
    await pumpEventQueue();
    expect(stages, isEmpty);
  });

  test('it is never up to date with something unsent', () async {
    final states = <SyncState>[];
    await device.add('before the start');
    device.start(longest: const Duration(minutes: 1));
    device.cubit!.stream.listen(states.add);
    await device.reaches(SyncStage.upToDate);
    await device.add('bread');
    await device.reaches(SyncStage.working, unsent: 1);
    // Another edit comes while the first is on its way.
    device.line.meanwhile = () async {
      await device.add('meanwhile');
      await pumpEventQueue();
    };
    await device.reaches(SyncStage.upToDate);
    expect(await device.unsent(), 0);
    expect(
      states.where((s) => s.stage == SyncStage.upToDate && s.unsent > 0),
      isEmpty,
    );
  });

  test('a round is told also when something is still unsent', () async {
    await device.startAndHear();
    var rounds = 0;
    device.cubit!.rounds.listen((_) => rounds++);
    device.line.meanwhile = () async {
      await device.add('meanwhile');
      await pumpEventQueue();
    };
    await device.cubit!.tryNow();
    await pumpEventQueue();
    expect(rounds, 1);
    expect(device.cubit!.state, (stage: SyncStage.working, unsent: 1));

    device.line.cut = true;
    await device.cubit!.tryNow();
    await pumpEventQueue();
    expect(rounds, 1);
  });

  test('there is one round at a time', () async {
    device.start(longest: const Duration(minutes: 1));
    await device.reaches(SyncStage.upToDate);
    await wait(100);
    final other = TestDevice(server, me);
    await other.sync.run();
    await other.add('meanwhile');
    var inside = 0, most = 0;
    device.line
      ..onTry = () {
        most = ++inside > most ? inside : most;
      }
      ..onAnswer = () => inside--;
    // The answer of the first round is on its way when the other sends.
    device.line.meanwhile = () async {
      await other.sync.run();
      unawaited(device.cubit!.tryNow());
    };
    await Future.wait([device.cubit!.tryNow(), device.cubit!.tryNow()]);
    expect(await device.titles(), ['meanwhile']);
    expect(most, 1);
  });

  test('closing in the middle of a round is silent', () async {
    await device.add('bread');
    device.line.meanwhile = () async {
      await device.cubit!.close();
      await device.db.close();
    };
    device.start();
    await wait(500);
    expect(device.heard.errors, isEmpty);
    expect(device.server.listeners, 0);
  });
}
