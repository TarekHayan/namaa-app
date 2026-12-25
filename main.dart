import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart'
    show SizedBox, WidgetsFlutterBinding, runApp;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' as raw;

class Db extends GeneratedDatabase {
  Db(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];
}

QueryExecutor open(File file, String? key) => NativeDatabase.createInBackground(
  file,
  setup: (db) {
    if (db.select('pragma cipher').isEmpty) throw StateError('no cipher');
    if (key != null) db.execute("pragma key = \"x'$key'\"");
    db.execute('pragma journal_mode = wal');
  },
);

const storage = FlutterSecureStorage(
  iOptions: IOSOptions(
    accessibility: KeychainAccessibility.first_unlock_this_device,
  ),
  mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  wOptions: WindowsOptions(useBackwardCompatibility: false),
);

late final File report;

void say(String line) {
  // ignore: avoid_print
  print('CHECK $line');
  report.writeAsStringSync('CHECK $line\n', mode: FileMode.append, flush: true);
}

String randomHex(int bytes) {
  final random = Random.secure();
  return [
    for (var i = 0; i < bytes; i++)
      random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();
}

/// Without a keyring Linux has nowhere safe, so a file of the user stands in.
Future<String?> readSecret(Directory dir, String name) async {
  final own = File(p.join(dir.path, '$name.secret'));
  if (own.existsSync()) return own.readAsStringSync();
  return storage.read(key: name);
}

Future<String> writeSecret(Directory dir, String name, String value) async {
  try {
    await storage.write(key: name, value: value);
    return 'the system';
  } on PlatformException catch (e) {
    say('the system refused to keep a secret: ${e.code} | ${e.message}');
    final own = File(p.join(dir.path, '$name.secret'))..createSync();
    await Process.run('chmod', ['600', own.path]);
    own.writeAsStringSync(value, flush: true);
    return 'a file, ${own.statSync().modeString()}';
  }
}

Future<void> firstStart(Directory dir, File file) async {
  final watch = Stopwatch()..start();
  try {
    final nothing = await storage
        .read(key: 'key')
        .timeout(const Duration(seconds: 20));
    say(
      'asking for a secret that is not there: ${nothing ?? 'nothing'} '
      '(${watch.elapsedMilliseconds} ms)',
    );
  } on Object catch (e) {
    say(
      'asking for a secret that is not there: '
      '${e is PlatformException ? '${e.code} | ${e.message}' : e} '
      '(${watch.elapsedMilliseconds} ms)',
    );
  }

  final key = randomHex(32);
  watch.reset();
  final where = await writeSecret(dir, 'key', key);
  say('the key is kept by $where (${watch.elapsedMilliseconds} ms)');
  watch.reset();
  say(
    'the key comes back: ${await readSecret(dir, 'key') == key} '
    '(${watch.elapsedMilliseconds} ms)',
  );
  final long = randomHex(4000);
  await writeSecret(dir, 'long', long);
  say(
    'a value of 8000 letters comes back: '
    '${await readSecret(dir, 'long') == long}',
  );

  watch.reset();
  final db = Db(open(file, key));
  await db.customStatement(
    'create table t (id integer primary key, words text not null)',
  );
  say('created: ${watch.elapsedMilliseconds} ms');
  watch.reset();
  await db.transaction(() async {
    for (var i = 0; i < 5000; i++) {
      await db.customStatement('insert into t (words) values (?)', [
        'secret-words-$i',
      ]);
    }
  });
  say('5000 inserts in one transaction: ${watch.elapsedMilliseconds} ms');
  await db.close();

  final bytes = file.readAsBytesSync();
  say(
    'the file is plain SQLite: '
    '${latin1.decode(bytes.sublist(0, 15)) == 'SQLite format 3'}',
  );
  say(
    'the words are readable in the file: '
    '${latin1.decode(bytes).contains('secret-words')}',
  );

  for (final (name, wrong) in [('a wrong key', '00' * 32), ('no key', null)]) {
    final bad = Db(open(file, wrong));
    try {
      await bad.customSelect('select count(*) c from t').getSingle();
      say('opened with $name: YES, BAD');
    } on Object catch (e) {
      say('opened with $name: refused (${'$e'.split('\n').first})');
    }
    try {
      await bad.close();
    } on Object catch (_) {}
  }
}

Future<void> secondStart(Directory dir, File file) async {
  final key = await readSecret(dir, 'key');
  say('the key is still there after closing: ${key != null}');
  say(
    'the long value is still there: '
    '${(await readSecret(dir, 'long'))?.length == 8000}',
  );
  final watch = Stopwatch()..start();
  final db = Db(open(file, key));
  final rows = await db.customSelect('select count(*) c from t').getSingle();
  say(
    'opened again with the key: ${rows.read<int>('c')} rows '
    '(${watch.elapsedMilliseconds} ms)',
  );
  await db.close();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SizedBox());
  final dir = await getApplicationSupportDirectory();
  dir.createSync(recursive: true);
  report = File(p.join(dir.path, 'report.txt'));
  final file = File(p.join(dir.path, 'check.db'));
  final first = !file.existsSync();
  if (first && report.existsSync()) report.deleteSync();
  try {
    say(
      '${first ? 'FIRST' : 'SECOND'} START on ${Platform.operatingSystem} '
      '${Platform.operatingSystemVersion}, SQLite '
      '${raw.sqlite3.version.libVersion}',
    );
    say(
      'folder: ${dir.path.replaceAll(RegExp(r'(?<=/(Users|home)/)[^/]+'), '~')}',
    );
    first ? await firstStart(dir, file) : await secondStart(dir, file);
    say('END');
  } on Object catch (e, s) {
    say('FAILED $e');
    say('$s'.split('\n').take(6).join(' | '));
    say('END');
  }
  if (!Platform.isIOS && !Platform.isAndroid) exit(0);
}
