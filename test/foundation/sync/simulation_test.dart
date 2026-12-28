@Timeout(Duration(minutes: 10))
library;

import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import '../../support/notes_database.drift.dart';
import '../../support/test_device.dart';
import '../../support/test_server.dart';

/// Four devices of two accounts do random things: offline for long, with wrong
/// clocks, losing answers and editing in the middle of a push. In the end all
/// of them, and the server, have the latest edit of every field.
///
/// NAMAA_SIMULATION=first:count runs other seeds than the usual ones.
void main() {
  final [first, count] = (Platform.environment['NAMAA_SIMULATION'] ?? '1:12')
      .split(':')
      .map(int.parse)
      .toList();

  const smallPages = {'page int default 500': 'page int default 4'};

  Future<List<String>> run(Map<String, String> server, int seed) async {
    final running = await LocalServer.start(broken: server);
    try {
      return await _Simulation(running, seed).run();
    } finally {
      await running.stop();
    }
  }

  test('all devices end with the latest edit of every field', () async {
    final server = await LocalServer.start(broken: smallPages);
    addTearDown(server.stop);
    final edits = <int>[];
    for (var seed = first; seed < first + count; seed++) {
      final simulation = _Simulation(server, seed);
      expect(await simulation.run(), isEmpty, reason: 'seed $seed');
      edits.add(simulation.edits);
    }
    printOnFailure('$edits');
    expect(edits.fold(0, (sum, n) => sum + n), greaterThan(count * 20));
  });

  // The simulation would notice.
  for (final (name, broken) in [
    (
      'the last to arrive wins',
      {'or field_time > coalesce(': 'or 1e15 > coalesce('},
    ),
    (
      'a page skips the rest',
      {
        'when mine.id = last.scope then last.version':
            'when mine.id = last.scope then mine.version',
      },
    ),
    (
      'a removed Member still writes',
      {'where scope_id = scope and account_id = me': 'where scope_id = scope'},
    ),
  ]) {
    test('it fails when $name', () async {
      for (var seed = 1; seed <= 10; seed++) {
        if ((await run({...smallPages, ...broken}, seed)).isNotEmpty) return;
      }
      fail('nobody noticed');
    });
  }
}

class _Simulation {
  _Simulation(this._server, int seed) : _random = Random(seed);

  final LocalServer _server;
  final Random _random;
  int edits = 0;

  /// The true time.
  int _world = DateTime.utc(2026).millisecondsSinceEpoch;

  /// For every note: its scope, and the latest value of each field.
  final _latest = <String, (String scope, Map<String, (int, Object?)>)>{};

  T _pick<T>(List<T> from) => from[_random.nextInt(from.length)];
  bool _chance(double part) => _random.nextDouble() < part;

  Future<List<String>> run() async {
    final a = await _server.account(), b = await _server.account();
    final shared = const Uuid().v4();
    final devices = [
      for (final account in [a, a, b, b])
        () {
          final error = _pick([
            Duration.zero,
            Duration.zero,
            const Duration(hours: -1),
            const Duration(hours: 2),
            const Duration(seconds: 90),
            const Duration(days: 365),
            const Duration(days: -365),
          ]).inMilliseconds;
          return TestDevice(
            _server,
            account,
            now: () => _world + error,
            mostRecords: 1 + _random.nextInt(8),
          );
        }(),
    ];
    await _pass(1000);
    await _add(devices.first, shared);
    await _sync(devices.first);
    await _server.addMember(shared, b);
    for (final device in devices) {
      await _sync(device);
    }

    for (var step = 0; step < 90; step++) {
      await _pass(1000 + _random.nextInt(600000));
      final device = _pick(devices);
      final what = _random.nextDouble();
      if (what < 0.12) {
        device.line.cut = !device.line.cut;
      } else if (what < 0.3) {
        await _add(device, _chance(0.7) ? shared : device.account);
      } else if (what < 0.75) {
        await _edit(device);
      } else {
        await _sync(device, wild: true);
      }
    }

    for (final device in devices) {
      device.line.cut = false;
    }
    for (var round = 0; round < 3; round++) {
      for (final device in devices) {
        await _pass(1000);
        await _sync(device);
      }
    }
    return [
      for (final (i, device) in devices.indexed)
        ...await _compare('device $i', device, shared),
      ...await _leaving(devices, shared, b),
    ];
  }

  /// Time goes on, for the server too.
  Future<void> _pass(int milliseconds) {
    _world += milliseconds;
    return _server.setNow(DateTime.fromMillisecondsSinceEpoch(_world));
  }

  Future<void> _sync(TestDevice device, {bool wild = false}) async {
    if (wild) {
      device.line.loseAnswer = _chance(0.15);
      if (_chance(0.3)) {
        device.line.meanwhile = () async {
          _world += 1000;
          await _edit(device);
          _world += 1000;
        };
      }
    }
    try {
      await device.sync.run();
    } on Object {
      if (!wild) rethrow;
    }
    device.line
      ..loseAnswer = false
      ..meanwhile = null;
  }

  Future<void> _add(TestDevice device, String scope) async {
    final title = 'title ${_random.nextInt(1 << 30)}';
    final id = await device.add(title, scope: scope);
    _latest[id] = (
      scope,
      {
        'title': (_world, title),
        'body': (_world, null),
        'done': (_world, false),
        'weight': (_world, 0.0),
        'deleted': (_world, false),
      },
    );
    edits++;
  }

  Future<void> _edit(TestDevice device) async {
    final notes = await device.db.select(device.db.notes).get();
    if (notes.isEmpty) return;
    final note = _pick(notes..sort((x, y) => x.id.compareTo(y.id)));
    final field = _pick(['title', 'body', 'done', 'weight', 'deleted']);
    final Object? value = switch (field) {
      'title' => 'title ${_random.nextInt(1 << 30)}',
      'body' => _chance(0.2) ? null : 'body ${_random.nextInt(1 << 30)}',
      'weight' => _random.nextInt(100) / 4,
      'deleted' => _chance(0.7),
      _ => _chance(0.5),
    };
    if (_fields(note)[field] == value) return;
    await device.edit(note.id, switch (field) {
      'title' => NotesCompanion(title: Value(value! as String)),
      'body' => NotesCompanion(body: Value(value as String?)),
      'weight' => NotesCompanion(weight: Value(value! as double)),
      'deleted' => NotesCompanion(deleted: Value(value! as bool)),
      _ => NotesCompanion(done: Value(value! as bool)),
    });
    final latest = _latest[note.id]!.$2;
    if (_world > latest[field]!.$1) latest[field] = (_world, value);
    edits++;
  }

  static Map<String, Object?> _fields(Note note) => {
    'title': note.title,
    'body': note.body,
    'done': note.done,
    'weight': note.weight,
    'deleted': note.deleted,
  };

  /// What is wrong with [device].
  Future<List<String>> _compare(
    String name,
    TestDevice device,
    String shared,
  ) async {
    final problems = <String>[];
    final notes = await device.db.select(device.db.notes).get();
    final expected = {
      for (final MapEntry(key: id, value: (scope, _)) in _latest.entries)
        if (scope == shared || scope == device.account) id,
    };
    final found = {for (final note in notes) note.id};
    if (!found.containsAll(expected) || !expected.containsAll(found)) {
      problems.add('$name has ${found.length} notes, not ${expected.length}');
    }
    final onServer = {
      for (final row in await _server.admin(
        "select id, data from public.records "
        "where scope_id in ('$shared', '${device.account}')",
      ))
        row['id']: row['data'] as Map<String, dynamic>,
    };
    for (final note in notes) {
      _fields(note).forEach((field, value) {
        final (_, latest) = _latest[note.id]!.$2[field]!;
        if (value != latest) {
          problems.add('$name: $field is $value, the latest edit was $latest');
        }
        final there = onServer[note.id]?[field];
        final here = value is bool ? (value ? 1 : 0) : value;
        if (there != here) {
          problems.add('$name: $field differs from the server');
        }
      });
    }
    if (await device.unsent() > 0) problems.add('$name still has edits');
    return problems;
  }

  /// [account] is taken out of the shared scope while an edit waits.
  Future<List<String>> _leaving(
    List<TestDevice> devices,
    String shared,
    String account,
  ) async {
    final device = devices[2];
    final note =
        (await (device.db.select(device.db.notes)
                  ..where((n) => n.scopeId.equals(shared))
                  ..limit(1))
                .get())
            .single;
    await _pass(1000);
    await device.edit(note.id, const NotesCompanion(title: Value('too late')));
    await _server.removeMember(shared, account);
    await _sync(device);
    final left = await (device.db.select(
      device.db.notes,
    )..where((n) => n.scopeId.equals(shared))).get();
    await _sync(devices.first);
    return [
      if (left.isNotEmpty) 'the removed Member still has the scope',
      if (await device.unsent() > 0) 'the removed Member still has edits',
      if ((await devices.first.note(note.id)).title == 'too late')
        'an edit of a removed Member got in',
    ];
  }
}
