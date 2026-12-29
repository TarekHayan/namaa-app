import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/core/sign_in/logic/sign_out_cubit.dart';
import 'package:namaa/foundation/account/account_state.dart';

import '../../support/account_device.dart';
import '../../support/notes_database.dart';
import '../../support/notes_database.drift.dart';
import '../../support/test_device.dart';
import '../../support/test_server.dart';

/// The whole of signing out under the screens: the real files, session and
/// synchronization, and the question.
void main() {
  late LocalServer server;

  setUpAll(() async => server = await LocalServer.start());
  tearDownAll(() => server.stop());

  test('another account sees nothing of the first, and what the first had '
      'unsent goes out when it signs in again', () async {
    final first = await server.account(), second = await server.account();
    final device = AccountDevice(server, build: NotesDatabase.new);
    await device.start();
    NotesDatabase db() => device.opened.db as NotesDatabase;
    Future<List<String>> notes() async => [
      for (final note in await db().select(db().notes).get()) note.title,
    ];
    Future<void> until(bool Function(int unsent) reached) async {
      final sync = device.opened.sync;
      if (reached(sync.state.unsent)) return;
      await sync.stream
          .firstWhere((state) => reached(state.unsent))
          .timeout(const Duration(seconds: 20));
    }

    Future<void> signOut(SignOutLine said) async {
      final question = SignOutCubit(device.opened.sync, device.account);
      expect(question.state.line, said);
      final out = device.account.stream.firstWhere((s) => s is SignedOut);
      question.confirm(still: true);
      await out;
      await question.close();
    }

    expect(await device.signIn(first), isNull);
    device.line.cut = true;
    await db()
        .into(db().notes)
        .insert(NotesCompanion.insert(title: const Value('mine')));
    await until((unsent) => unsent == 1);
    // The device learns that the server cannot be reached.
    await device.opened.sync.tryNow();
    await signOut(SignOutLine.offline);

    device.line.cut = false;
    expect(await device.signIn(second), isNull);
    expect(await notes(), isEmpty);
    expect(device.opened.sync.state.unsent, 0);
    await signOut(SignOutLine.allHere);
    expect(await TestDevice(server, second).pulled(), isEmpty);

    expect(await device.signIn(first), isNull);
    expect(await notes(), ['mine']);
    await device.opened.sync.tryNow();
    await until((unsent) => unsent == 0);
    expect(await TestDevice(server, first).pulled(), ['mine']);
  });
}

extension on TestDevice {
  /// The titles that the server gives to a new device.
  Future<List<String>> pulled() async {
    await sync.run();
    return titles();
  }
}
