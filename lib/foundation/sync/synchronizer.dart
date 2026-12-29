import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:namaa/foundation/errors/error_reporter.dart';
import 'package:namaa/foundation/sync/sync_schema.dart';
import 'package:namaa/foundation/sync/sync_server.dart';
import 'package:namaa/foundation/sync/sync_tables.dart';
import 'package:namaa/foundation/sync/synced_table.dart';

/// Which record: its table and its id.
typedef _Record = ({String kind, String id});

/// When the server was asked and when the answer came, by the clock of this
/// device, and the time on the server in between.
typedef _Moment = ({int sent, int received, int server});

/// Makes the synchronized tables of an account the same as on the server.
///
/// The server merges. This side sends the fields that were edited here, with
/// their times, and takes the server's value for every other field.
class Synchronizer {
  Synchronizer(
    this._db,
    this._server,
    this._reporter, {
    this._now = deviceClock,
    this._mostRecords = 200,
  });

  final GeneratedDatabase _db;
  final SyncServer _server;
  final ErrorReporter _reporter;
  final int Function() _now;

  String get _accountId => _server.accountId;

  late final _tables = {
    for (final table in syncedTables(_db)) table.actualTableName: table,
  };

  /// What the server takes at once.
  final int _mostRecords;
  static const _mostLetters = 1000000;

  /// How many records have edits that the server does not have yet, and how many
  /// edits are ready to be sent. It speaks up at every edit.
  Stream<({int unsent, int ready})> get waiting => _db
      .customSelect(
        'select count(distinct kind || id) as unsent, '
        'count(*) filter (where refused is null) as ready from outbox',
        readsFrom: {
          _db.allTables.firstWhere((t) => t.actualTableName == 'outbox'),
        },
      )
      .map(
        (row) =>
            (unsent: row.read<int>('unsent'), ready: row.read<int>('ready')),
      )
      .watchSingle();

  /// Whether the server has more than was read here. It [told] the last version
  /// of some scopes, or null for one that came or went.
  Future<bool> isBehind(Map<String, int?> told) async {
    final read = await _cursors('select id, cursor from sync_scopes');
    return told.entries.any((entry) {
      final version = entry.value, cursor = read[entry.key];
      return version == null || cursor == null || cursor < version;
    });
  }

  /// Whether all that the server had has arrived here once.
  Future<bool> isComplete() async {
    final clock = await _db
        .customSelect('select complete from sync_clock')
        .getSingle();
    return clock.read<bool>('complete');
  }

  /// Sends and takes until there is nothing left. One at a time.
  Future<void> run() async {
    while (await _push()) {}
    while (await _pull()) {}
    if (!await isComplete()) {
      await _db.customStatement('update sync_clock set complete = 1');
    }
  }

  /// What was refused is tried again.
  Future<void> retryRefused() =>
      _db.customStatement('update outbox set refused = null');

  /// Whether there is more to send.
  Future<bool> _push() async {
    final parcel = await _db.transaction(_pack);
    if (parcel == null) return false;
    final sent = _now();
    final answer = await _server.push(
      clock: sent + parcel.ahead,
      newScopes: parcel.newScopes,
      changes: parcel.changes,
    );
    final received = _now();
    final refused = {
      ...parcel.refused,
      for (final change in answer.refused)
        (kind: change.kind, id: change.id): change.reason,
    };
    refused.forEach((record, reason) {
      if (reason == RefusedChange.unknown) return;
      _reporter.report(ChangeRefused(record.kind, reason), StackTrace.current);
    });
    await _write(
      (batch) {
        for (final scope in parcel.newScopes) {
          batch.customStatement(
            'update sync_scopes set is_new = 0 where id = ?',
            [scope],
          );
        }
        for (final (:record, :field, :scope, :time) in parcel.edits) {
          // An edit that was made meanwhile has a later time, and stays.
          const same = 'where kind = ? and id = ? and field = ? and time = ?';
          final args = [record.kind, record.id, field, time];
          switch (refused[record]) {
            case null:
              batch.customStatement('delete from outbox $same', args);
            case RefusedChange.unknown:
              batch.customStatement(_queueWhole('values (?, ?, ?)'), [
                record.kind,
                record.id,
                scope,
              ]);
            case final reason:
              batch.customStatement('update outbox set refused = ? $same', [
                reason,
                ...args,
              ]);
          }
        }
        answer.versions.forEach((scope, versions) {
          // Nobody else changed anything since the last pull, so there is
          // nothing of these versions left to read.
          batch.customStatement(
            'update sync_scopes set cursor = ? where id = ? and cursor = ?',
            [versions.$2, scope, versions.$1],
          );
        });
      },
      answer.records,
      (sent: sent, received: received, server: answer.now),
    );
    return true;
  }

  /// Whether there is more to take.
  Future<bool> _pull() async {
    final known = await _cursors(
      'select id, cursor from sync_scopes where is_new = 0',
    );
    final sent = _now();
    final answer = await _server.pull(known);
    final received = _now();
    final cursors = answer.cursors;
    await _write(
      (batch) {
        for (final scope in known.keys) {
          if (cursors.containsKey(scope)) continue;
          if (scope == _accountId) {
            _restore(batch);
          } else {
            _leave(batch, scope);
          }
        }
        cursors.forEach((scope, cursor) {
          if (known[scope] == cursor) return;
          batch.customStatement(
            'insert into sync_scopes (id, cursor, is_new) values (?, ?, 0) '
            'on conflict (id) do update set cursor = excluded.cursor, is_new = 0',
            [scope, cursor],
          );
        });
      },
      answer.records,
      (sent: sent, received: received, server: answer.now),
    );
    return answer.more;
  }

  /// How far each scope of [query] was read.
  Future<Map<String, int>> _cursors(String query) async => {
    for (final row in await _db.customSelect(query).get())
      row.read<String>('id'): row.read<int>('cursor'),
  };

  /// The next edits to send, with the values as they are now.
  Future<_Parcel?> _pack() async {
    final scopes = await _db
        .customSelect(
          'select id from sync_scopes where is_new = 1 limit $_mostRecords',
        )
        .get();
    final waiting = await _db
        .customSelect(
          'select * from outbox where refused is null '
          'order by time limit ${_mostRecords * 5}',
        )
        .get();
    if (scopes.isEmpty && waiting.isEmpty) return null;

    final clock = await _db
        .customSelect('select ahead from sync_clock')
        .getSingle();

    final edits = <_Record, List<_Edit>>{};
    for (final row in waiting) {
      final record = _recordOf(row);
      if (!edits.containsKey(record) && edits.length == _mostRecords) break;
      (edits[record] ??= []).add((
        record: record,
        field: row.read<String>('field'),
        scope: row.read<String>('scope_id'),
        time: row.read<int>('time'),
      ));
    }
    final rows = await _rows(edits.keys);
    final parcel = _Parcel(
      newScopes: [for (final scope in scopes) scope.read<String>('id')],
      ahead: clock.read<int>('ahead'),
    );
    var letters = 0;
    for (final MapEntry(key: record, value: edits) in edits.entries) {
      final Json change;
      try {
        change = _change(record, edits, rows[record]!);
        letters += jsonEncode(change).length;
      } on Object catch (_) {
        // It would stand in the way of all the others.
        parcel.refused[record] = 'cannot_be_sent';
        parcel.edits.addAll(edits);
        continue;
      }
      if (letters > _mostLetters && parcel.changes.isNotEmpty) break;
      parcel.changes.add(change);
      parcel.edits.addAll(edits);
    }
    return parcel;
  }

  static _Record _recordOf(QueryRow row) =>
      (kind: row.read<String>('kind'), id: row.read<String>('id'));

  Json _change(_Record record, List<_Edit> edits, Json row) {
    final times = {for (final edit in edits) edit.field: edit.time};
    final base = times.remove(Outbox.whole);
    final fields = base == null
        ? times.keys
        : syncedFields(_tables[record.kind]!);
    return {
      'scope': edits.first.scope,
      'kind': record.kind,
      'id': record.id,
      'base': ?base,
      'times': times,
      'fields': {for (final field in fields) field: _sendable(row[field])},
    };
  }

  /// Pasted text can have a letter that nobody sees and no server takes.
  static Object? _sendable(Object? value) =>
      value is String ? value.replaceAll('\u0000', '') : value;

  Future<Map<_Record, Json>> _rows(Iterable<_Record> records) async {
    final ids = <String, List<String>>{};
    for (final (:kind, :id) in records) {
      (ids[kind] ??= []).add(id);
    }
    return {
      for (final MapEntry(key: kind, value: ids) in ids.entries)
        for (final row
            in await _db
                .customSelect(
                  'select * from "$kind" '
                  'where id in (${List.filled(ids.length, '?').join(', ')})',
                  variables: [for (final id in ids) Variable(id)],
                )
                .get())
          (kind: kind, id: row.read<String>('id')): row.data,
    };
  }

  /// Writes what the server said, which is not an edit of the user.
  Future<void> _write(
    void Function(Batch batch) first,
    List<ServerRecord> records,
    _Moment moment,
  ) => _db.transaction(() async {
    await _db.customStatement('update sync_clock set applying = 1');
    await _db.batch((batch) {
      first(batch);
      _setClock(batch, moment);
    });
    if (records.isNotEmpty) {
      final waiting = <_Record, Set<String>>{};
      for (final row
          in await _db
              .customSelect('select kind, id, field from outbox')
              .get()) {
        final record = _recordOf(row);
        (waiting[record] ??= {}).add(row.read<String>('field'));
      }
      await _db.batch((batch) {
        for (final record in records) {
          _take(
            batch,
            record,
            waiting[(kind: record.kind, id: record.id)] ?? const {},
          );
        }
      });
    }
    await _db.customStatement('update sync_clock set applying = 0');
  });

  /// Takes the server's value for every field that has no edit [waiting] here.
  void _take(Batch batch, ServerRecord record, Set<String> waiting) {
    final table = _tables[record.kind];
    // A newer version of the app has more tables.
    if (table == null || waiting.contains(Outbox.whole)) return;
    // Another Member could try to reach into what is private.
    final private = !(table as SyncedTable).shareable;
    if (private && record.scope != _accountId) return;
    final values = <String, Object?>{};
    for (final column in table.$columns) {
      final field = column.name;
      if (SyncedTable.fixed.contains(field) ||
          waiting.contains(field) ||
          !record.data.containsKey(field)) {
        continue;
      }
      if (_fits(column, record.data[field])) {
        values[field] = record.data[field];
      } else {
        _reporter.report(ValueRefused(record.kind, field), StackTrace.current);
      }
    }
    final names = ['created_by', ...values.keys.map((field) => '"$field"')];
    batch.customStatement(
      'insert into "${record.kind}" (id, scope_id, ${names.join(', ')}) '
      'values (?, ?${', ?' * names.length}) on conflict (id) do update set '
      '${names.map((name) => '$name = excluded.$name').join(', ')} '
      'where scope_id = excluded.scope_id',
      [record.id, record.scope, record.author, ...values.values],
      [TableUpdate.onTable(table)],
    );
  }

  /// Whether the app can read [value] from [column]. The server does not check
  /// it, and another device may run another version.
  static bool _fits(GeneratedColumn column, Object? value) => value == null
      ? column.$nullable
      : switch (column.type) {
          DriftSqlType.bool => value == 0 || value == 1,
          DriftSqlType.int || DriftSqlType.bigInt => value is int,
          DriftSqlType.double => value is num,
          DriftSqlType.string => value is String,
          DriftSqlType.dateTime =>
            value is String && DateTime.tryParse(value) != null,
          _ => false,
        };

  /// The account is not a Member of [scope] any more.
  void _leave(Batch batch, String scope) {
    for (final MapEntry(key: kind, value: table) in _tables.entries) {
      batch.customStatement(
        'delete from "$kind" where scope_id = ?',
        [scope],
        [TableUpdate.onTable(table)],
      );
    }
    batch
      ..customStatement('delete from outbox where scope_id = ?', [scope])
      ..customStatement('delete from sync_scopes where id = ?', [scope]);
  }

  /// The server does not know the private scope any more. It is the account's
  /// in any case, so the server gets it back from here.
  void _restore(Batch batch) {
    batch
      ..customStatement(
        'update sync_scopes set is_new = 1, cursor = 0 where id = ?',
        [_accountId],
      )
      ..customStatement('update outbox set refused = null where scope_id = ?', [
        _accountId,
      ]);
    for (final kind in _tables.keys) {
      batch.customStatement(
        _queueWhole(
          "select '$kind', id, scope_id from \"$kind\" "
          'where scope_id = ?',
        ),
        [_accountId],
      );
    }
  }

  /// Sends whole records, whose kind, id and scope are in [source], as if they
  /// were made long ago: any real edit is newer.
  static String _queueWhole(String source) =>
      "insert into outbox (kind, id, scope_id, field, time) "
      "select *, '${Outbox.whole}', 1 from ($source) where true "
      'on conflict do nothing';

  /// Corrects the clock of the device by the one of the server.
  static void _setClock(Batch batch, _Moment moment) {
    final ahead = moment.server - (moment.sent + moment.received) ~/ 2;
    // Later than all the server knows, and than every edit made here so far.
    final latest = max(moment.server + 1, moment.received + ahead);
    batch
      // The clock went ahead since the last time, and the edits with it.
      ..customStatement(
        'update outbox set time = max(0, min(?, '
        'time - max(0, (select ahead from sync_clock) - ?))) where time > ?',
        [latest, ahead, latest],
      )
      ..customStatement(
        'update sync_clock set ahead = ?, last = ?',
        [ahead, latest],
        const [TableUpdate('outbox')],
      );
  }
}

typedef _Edit = ({_Record record, String field, String scope, int time});

/// One push.
class _Parcel {
  _Parcel({required this.newScopes, required this.ahead});

  final List<String> newScopes;

  /// What the server's clock was ahead of this device's the last time.
  final int ahead;
  final List<Json> changes = [];

  /// The rows of the outbox that [changes] came from.
  final List<_Edit> edits = [];

  /// What this device already knows it cannot send, and why.
  final Map<_Record, String> refused = {};
}

/// The server, or this device, did not accept an edit. It waits in the outbox.
class ChangeRefused implements Exception {
  const ChangeRefused(this.kind, this.reason);

  final String kind;
  final String reason;

  @override
  String toString() => 'A change in $kind was refused: $reason';
}

/// The server has a value that this version cannot read. It was left out.
class ValueRefused implements Exception {
  const ValueRefused(this.kind, this.field);

  final String kind;
  final String field;

  @override
  String toString() => 'A value of $kind.$field cannot be read here';
}
