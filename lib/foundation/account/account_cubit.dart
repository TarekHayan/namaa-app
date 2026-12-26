import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/account/open_account.dart';
import 'package:namaa/foundation/account/server_session.dart';
import 'package:namaa/foundation/database/account_files.dart';
import 'package:namaa/foundation/errors/error_reporter.dart';
import 'package:namaa/foundation/failure.dart';
import 'package:namaa/foundation/settings/device_settings_cubit.dart';
import 'package:namaa/foundation/sync/sync_cubit.dart';
import 'package:namaa/foundation/sync/sync_server.dart';
import 'package:namaa/foundation/sync/synchronizer.dart';

/// Makes the database of an account out of its file. It lists the tables of
/// the Sections, which the foundation does not know.
typedef BuildDatabase = GeneratedDatabase Function(QueryExecutor file);

/// Keeps who uses the app on this device. The device decides that, not the
/// server: an account stays open without internet, and when the server forgets
/// this device.
class AccountCubit extends Cubit<AccountState> {
  AccountCubit({
    required this._settings,
    required this._session,
    required this._files,
    required this._build,
    required this._reporter,
  }) : super(const AccountOpening());

  final DeviceSettingsCubit _settings;
  final ServerSession _session;
  final AccountFiles _files;
  final BuildDatabase _build;
  final ErrorReporter _reporter;

  StreamSubscription<String?>? _language;
  Future<void> _last = Future.value();

  /// Opens the account that was open last.
  Future<void> open() => _alone(() async {
    if (state is SignedIn) return;
    final id = _settings.state.accountId;
    if (id == null) {
      emit(const SignedOut());
      // The app may have been closed in the middle of signing out.
      return _session.signOut();
    }
    try {
      await _enter(id);
    } on Object catch (e, stack) {
      _reporter.report(e, stack);
      emit(const AccountFailed());
    }
  });

  /// Signs in, or signs in again. Null means that it worked.
  Future<Failure?> signIn({required String email, required String password}) =>
      _alone(() async {
        try {
          final id = await _session.signIn(email: email, password: password);
          if (state case SignedIn(:final account)) {
            if (account.id == id) return null;
            await _leave(account);
          }
          await _enter(id);
          return null;
        } on Object catch (e, stack) {
          final failure = Failure.of(e);
          if (failure == Failure.unexpected) _reporter.report(e, stack);
          return failure;
        }
      });

  /// Closes the account on this device. What was not sent stays in its file and
  /// goes out when the account signs in here again.
  Future<void> signOut() => _alone(() async {
    if (state case SignedIn(:final account)) {
      await _leave(account);
      await _session.signOut();
    }
  });

  Future<void> _enter(String id) async {
    final db = await _files.open(id, _build);
    final server = SyncServer(await _session.start());
    final account = OpenAccount(
      id: id,
      db: db,
      sync: SyncCubit(
        db: db,
        accountId: id,
        synchronizer: Synchronizer(db, id, server, _reporter),
        server: server,
        session: _session,
        reporter: _reporter,
      ),
    );
    await _settings.change((s) => s.copyWith(accountId: id));
    _language = account.settings.language.listen(
      (language) => _settings.change((s) => s.copyWith(language: language)),
    );
    emit(SignedIn(account));
  }

  Future<void> _leave(OpenAccount account) async {
    unawaited(_language?.cancel());
    emit(const SignedOut());
    try {
      await _settings.change(
        (s) => s.copyWith(accountId: null, language: null),
      );
    } finally {
      await account.close();
    }
  }

  /// One at a time, so that an account is never opened twice.
  Future<T> _alone<T>(Future<T> Function() work) {
    final done = _last.then((_) => work());
    _last = done.then((_) {}, onError: (_) {});
    return done;
  }
}
