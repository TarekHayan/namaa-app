import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:namaa/foundation/database/damage.dart';
import 'package:namaa/foundation/database/secret_store.dart';
import 'package:namaa/foundation/errors/error_reporter.dart';
import 'package:namaa/foundation/sync/sync_schema.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

/// Opens the file of an account. Every account has its own file and its own
/// key, so no query can mix two accounts.
class AccountFiles {
  AccountFiles(this._folder, this._secrets, this._reporter);

  final Future<Directory> Function() _folder;
  final SecretStore _secrets;
  final ErrorReporter _reporter;

  /// Without its key, or damaged, the file is replaced by an empty one: the
  /// server has the rest. Damage that shows only later is noted beside the
  /// file, for the next time.
  Future<T> open<T extends GeneratedDatabase>(
    String accountId,
    T Function(QueryExecutor file) build,
  ) async {
    final folder = await (await _folder()).create(recursive: true);
    final file = File(p.join(folder.path, '$accountId.db'));
    final secret = 'file-key-$accountId';
    var key = await _secrets.read(secret);
    if (key == null) {
      if (file.existsSync()) {
        _reporter.report(const LostKey(), StackTrace.current);
        await _delete(file);
      }
      key = _newKey();
      await _secrets.write(secret, key);
    }
    try {
      return await _open(file, key, accountId, build);
    } on Object catch (e, stack) {
      if (!isDamage(e)) rethrow;
      _reporter.report(e, stack);
      await _delete(file);
      return _open(file, key, accountId, build);
    }
  }

  static Future<T> _open<T extends GeneratedDatabase>(
    File file,
    String key,
    String accountId,
    T Function(QueryExecutor file) build,
  ) async {
    final note = File('${file.path}$_noted');
    final db = build(
      NativeDatabase.createBackgroundConnection(
        file,
        setup: _setup(key, accountId),
      ).interceptWith(DamageWatch(note.createSync)),
    );
    try {
      // The file opens with the first question.
      final answer = await db
          .customSelect(
            note.existsSync() ? 'pragma quick_check(1)' : "select 'ok'",
          )
          .getSingle();
      if (answer.data.values.single != 'ok') throw const DamagedFile();
      if (note.existsSync()) await note.delete();
      return db;
    } on Object {
      await db.close();
      rethrow;
    }
  }

  /// It runs on another isolate, so it takes nothing else along.
  static DatabaseSetup _setup(String key, String accountId) => (raw) {
    unlockFile(raw, key);
    addAccountFunctions(raw, accountId);
  };

  static const _noted = '-damaged';

  static Future<void> _delete(File file) async {
    // The note goes last: the app can be killed in between.
    for (final end in const ['', '-wal', '-shm', '-journal', _noted]) {
      final part = File('${file.path}$end');
      if (part.existsSync()) await part.delete();
    }
  }

  /// 256 random bits.
  static String _newKey() {
    final random = Random.secure();
    return [
      for (var i = 0; i < 32; i++)
        random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
  }
}

/// The key of a file that exists was not on the device any more.
class LostKey implements Exception {
  const LostKey();

  @override
  String toString() => 'The key of an account file is gone; starting anew.';
}

/// Gives the key to a file that has just been opened.
@visibleForTesting
void unlockFile(Database raw, String key) {
  if (raw.select('pragma cipher').isEmpty) {
    throw StateError('This build of SQLite cannot encrypt.');
  }
  raw
    ..execute('pragma key = "x\'$key\'"')
    ..execute('pragma busy_timeout = 5000')
    ..execute('pragma journal_mode = wal');
}
