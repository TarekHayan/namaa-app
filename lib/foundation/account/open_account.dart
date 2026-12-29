import 'dart:async';

import 'package:drift/drift.dart';
import 'package:namaa/foundation/account/account_settings.dart';
import 'package:namaa/foundation/sync/sync_cubit.dart';

/// The account that is open: what it keeps on this device, and how it stays
/// the same as on the others.
class OpenAccount {
  OpenAccount({required this.id, required this.db, required this.sync})
    : settings = AccountSettingsStore(db, id);

  final String id;

  /// Every Section keeps its tables here.
  final GeneratedDatabase db;
  final SyncCubit sync;
  final AccountSettingsStore settings;

  int _places = 0;
  Completer<void>? _empty;

  /// A place that shows this account opened. It calls [left] when it is gone.
  void entered() => _places++;

  void left() {
    if (--_places == 0) _empty?.complete();
  }

  /// Closes the file, which stays with what was not sent. It waits for the
  /// places of the account, because they may save something on their way out.
  Future<void> close() async {
    await sync.close();
    if (_places > 0) await (_empty = Completer()).future;
    // Takes its turn after everything that is being written.
    await db.transaction(() async {});
    await db.close();
  }
}
