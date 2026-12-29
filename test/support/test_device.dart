import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:namaa/foundation/sync/sync_schema.dart';
import 'package:namaa/foundation/sync/sync_server.dart';
import 'package:namaa/foundation/sync/synchronizer.dart';

import 'heard_errors.dart';
import 'notes_database.dart';
import 'notes_database.drift.dart';
import 'test_server.dart';

/// One device of an account: the real tables and the real synchronization,
/// with a clock and a connection that the test holds.
class TestDevice {
  TestDevice(
    TestServer server,
    this.account, {
    int Function() now = deviceClock,
    int mostRecords = 200,
  }) : db = NotesDatabase(
         NativeDatabase.memory(
           setup: (raw) => addAccountFunctions(raw, account, now: now),
         ),
       ) {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    addTearDown(db.close);
    sync = Synchronizer(
      db,
      SyncServer(server.client(account, line), account),
      heard,
      now: now,
      mostRecords: mostRecords,
    );
  }

  final String account;
  final NotesDatabase db;
  final line = TestLine();
  final heard = HeardErrors();
  late final Synchronizer sync;

  Future<Note> note(String id) =>
      (db.select(db.notes)..where((n) => n.id.equals(id))).getSingle();

  Future<List<String>> titles() async => [
    for (final note
        in await (db.select(db.notes)
              ..where((n) => n.deleted.not())
              ..orderBy([(n) => OrderingTerm(expression: n.title)]))
            .get())
      note.title,
  ];

  Future<String> add(String title, {String? scope}) async =>
      (await db
              .into(db.notes)
              .insertReturning(
                NotesCompanion.insert(
                  title: Value(title),
                  scopeId: Value.absentIfNull(scope),
                ),
              ))
          .id;

  Future<void> edit(String id, NotesCompanion change) =>
      (db.update(db.notes)..where((n) => n.id.equals(id))).write(change);

  Future<int> unsent() => db.outbox.count().getSingle();
}

/// The connection of one device.
class TestLine extends http.BaseClient {
  final _inner = http.Client();

  bool cut = false;

  /// The next request arrives, but its answer does not.
  bool loseAnswer = false;

  /// The server answers every request with this error.
  String? refuse;

  /// What somebody on the way answers in place of the server, or null.
  http.Response? Function(http.BaseRequest request)? strange;

  /// Runs once, after the server has answered and before the device hears it.
  Future<void> Function()? meanwhile;

  /// Runs at every request, also when the line is cut, and at every answer.
  void Function()? onTry, onAnswer;

  /// The functions that were asked, the last at the end.
  final List<String> calls = [];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    onTry?.call();
    if (cut) throw http.ClientException('no internet');
    calls.add(request.url.pathSegments.last);
    if (strange?.call(request) case final said?) {
      return http.StreamedResponse(
        Stream.value(said.bodyBytes),
        said.statusCode,
        headers: said.headers,
        request: request,
      );
    }
    if (refuse case final code?) {
      final words = utf8.encode(jsonEncode({'code': code, 'message': 'no'}));
      return http.StreamedResponse(Stream.value(words), 400, request: request);
    }
    final answer = await http.Response.fromStream(await _inner.send(request));
    final work = meanwhile;
    meanwhile = null;
    await work?.call();
    onAnswer?.call();
    if (loseAnswer) {
      loseAnswer = false;
      throw http.ClientException('the answer is lost');
    }
    return http.StreamedResponse(
      Stream.value(answer.bodyBytes),
      answer.statusCode,
      headers: answer.headers,
      request: request,
    );
  }

  @override
  void close() => _inner.close();
}
