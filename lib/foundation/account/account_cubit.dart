import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/account/leaked_passwords.dart';
import 'package:namaa/foundation/account/open_account.dart';
import 'package:namaa/foundation/account/sent_codes.dart';
import 'package:namaa/foundation/account/server_session.dart';
import 'package:namaa/foundation/account/sign_in_problem.dart';
import 'package:namaa/foundation/database/account_files.dart';
import 'package:namaa/foundation/errors/error_reporter.dart';
import 'package:namaa/foundation/settings/device_settings_cubit.dart';
import 'package:namaa/foundation/sync/sync_cubit.dart';
import 'package:namaa/foundation/sync/sync_server.dart';
import 'package:namaa/foundation/sync/synchronizer.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthException, AuthSessionMissingException;

/// Makes the database of an account out of its file. It lists the tables of
/// the Sections, which the foundation does not know.
typedef BuildDatabase = GeneratedDatabase Function(QueryExecutor file);

/// Keeps who uses the app on this device. The device decides that, not the
/// server: an account stays open without internet. Only the server's clear word
/// that the session of this device has ended closes it.
class AccountCubit extends Cubit<AccountState> {
  AccountCubit({
    required this._settings,
    required this._session,
    required this._files,
    required this._build,
    required this._reporter,
    required this._leaked,
    required this.codes,
  }) : super(const AccountOpening()) {
    _ends = _session.endedByServer.listen(
      (_) => unawaited(_alone(_endedByServer)),
    );
  }

  final DeviceSettingsCubit _settings;
  final ServerSession _session;
  final AccountFiles _files;
  final BuildDatabase _build;
  final ErrorReporter _reporter;
  final LeakedPasswords _leaked;

  /// A screen reads from it how long the wait for the next code is.
  final SentCodes codes;

  /// The code that the server has taken, while its account is not open yet. A
  /// code works once, so a try that fails later goes on from here.
  ({CodeKind kind, String email})? _accepted;

  StreamSubscription<String?>? _language;
  late final StreamSubscription<void> _ends;

  /// Waits for the data of an account that is getting ready.
  StreamSubscription<SyncState>? _arriving;
  Future<void> _last = Future.value();

  /// Opens the account that was open last.
  Future<void> open() => _alone(() async {
    if (state is SignedIn || state is GettingReady) return;
    final id = _settings.state.accountId;
    if (id == null) {
      emit(const SignedOut());
      // The app may have been closed in the middle of signing out.
      return _session.signOut();
    }
    try {
      await _session.start();
      // The app may have been closed while the server was signing it out.
      if (_session.isGone) {
        final saved = _settings.change(
          (s) =>
              s.copyWith(accountId: null, language: null, endedByServer: true),
        );
        emit(const SignedOut());
        return await saved;
      }
      await _enter(id);
    } on Object catch (e, stack) {
      _reporter.report(e, stack);
      emit(const AccountFailed());
    }
  });

  /// Signs in, or signs in again. Null means that it worked, here and below.
  Future<SignInProblem?> signIn({
    required String email,
    required String password,
  }) => _attempt(() async {
    await _enterAs(await _session.signIn(email: email, password: password));
  });

  /// Makes an account and sends the code that confirms its email.
  Future<SignInProblem?> createAccount({
    required String email,
    required String password,
  }) => _attempt(() async {
    if (await _leaked.has(password)) throw SignInProblem.leakedPassword;
    // A code is already on its way.
    if (codes.untilNext(CodeKind.confirm, email) > Duration.zero) return;
    await _send(
      CodeKind.confirm,
      email,
      () => _session.signUp(email: email, password: password),
    );
  });

  /// Sends a code again, or starts a forgotten password. It never tells whether
  /// an email has an account.
  Future<SignInProblem?> sendCode(CodeKind kind, String email) =>
      _attempt(() async {
        if (codes.untilNext(kind, email) > Duration.zero) return;
        await _send(
          kind,
          email,
          () => switch (kind) {
            CodeKind.confirm => _session.sendCode(email),
            CodeKind.recover => _session.sendRecovery(email),
          },
        );
      });

  /// Confirms the email of a new account and opens it.
  Future<SignInProblem?> confirmEmail({
    required String email,
    required String code,
    required String password,
  }) => _attempt(() async {
    final id = await _accept(CodeKind.confirm, email, code);
    // Somebody else may have signed up with this email first, and the server
    // keeps their password.
    await _session.savePassword(password);
    // Only now: until here another code may be asked for.
    codes.used(CodeKind.confirm, email);
    await _enterAs(id);
  });

  /// Takes the code of a forgotten password. The account stays closed until
  /// there is a new one.
  Future<SignInProblem?> confirmRecovery({
    required String email,
    required String code,
  }) => _attempt(() async {
    await _accept(CodeKind.recover, email, code);
  });

  /// Saves the new password after [confirmRecovery] and opens the account.
  Future<SignInProblem?> chooseNewPassword(String password) => _attempt(
    () async {
      final accepted = _accepted;
      // Without a recovered session the flow starts over, with a code.
      if (accepted == null || !_isAccepted(CodeKind.recover, accepted.email)) {
        throw SignInProblem.wrongCode;
      }
      if (await _leaked.has(password)) throw SignInProblem.leakedPassword;
      try {
        await _session.savePassword(password);
        // The server does not end them when the password stays the same.
        await _session.endOthers();
      } on AuthException catch (e) {
        if (!_saysNoSession(e)) rethrow;
        // Another device ended this one, so the flow starts over too.
        _accepted = null;
        await _session.signOut();
        throw SignInProblem.wrongCode;
      }
      await _enterAs(_session.accountId!);
    },
  );

  /// Gives up a forgotten password after its code.
  Future<void> leaveRecovery() => _alone(() async {
    if (_accepted?.kind != CodeKind.recover) return;
    _accepted = null;
    await _session.signOut();
  });

  /// Closes the account on this device. What was not sent stays in its file and
  /// goes out when the account signs in here again.
  Future<void> signOut() => _alone(() async {
    if (state case SignedIn(:final account) || GettingReady(:final account)) {
      await _leave(account);
      _accepted = null;
      await _session.signOut();
    }
  });

  Future<void> _endedByServer() async {
    // Somebody may have signed in again meanwhile.
    if (_session.accountId != null) return;
    if (state case SignedIn(:final account) || GettingReady(:final account)) {
      _accepted = null;
      try {
        await _leave(account, byServer: true);
      } on Object catch (e, stack) {
        _reporter.report(e, stack);
      }
    }
  }

  Future<SignInProblem?> _attempt(Future<void> Function() work) =>
      _alone(() async {
        try {
          await work();
          return null;
        } on Object catch (e, stack) {
          final problem = SignInProblem.of(e);
          if (problem == SignInProblem.unexpected) _reporter.report(e, stack);
          return problem;
        }
      });

  /// Asks for an email, and remembers that its code is on the way.
  Future<void> _send(
    CodeKind kind,
    String email,
    Future<void> Function() ask,
  ) async {
    try {
      await ask();
      codes.sent(kind, email);
    } on Object catch (e) {
      // One went out less than a minute ago, also before a restart.
      final seconds = secondsUntilNextEmail(e);
      if (seconds == null) rethrow;
      codes.sent(kind, email, left: Duration(seconds: seconds));
    }
  }

  static bool _saysNoSession(AuthException e) =>
      e is AuthSessionMissingException ||
      const {
        'session_not_found',
        'session_expired',
        'user_not_found',
      }.contains(e.code);

  /// Signs this device in with the code, and answers with the id of the
  /// account.
  Future<String> _accept(CodeKind kind, String email, String code) async {
    if (_isAccepted(kind, email)) return _session.accountId!;
    try {
      final id = await _session.verify(kind, email, code);
      _accepted = (kind: kind, email: SentCodes.same(email));
      // A new account is not open before its password is saved.
      if (kind == CodeKind.recover) codes.used(kind, email);
      return id;
    } on Object catch (e) {
      if (SignInProblem.of(e) == SignInProblem.wrongCode &&
          codes.isOld(kind, email)) {
        throw SignInProblem.oldCode;
      }
      rethrow;
    }
  }

  /// Only while the session is still the one that the code gave.
  bool _isAccepted(CodeKind kind, String email) =>
      _accepted == (kind: kind, email: SentCodes.same(email)) &&
      SentCodes.same(_session.email ?? '') == SentCodes.same(email);

  /// Opens the account that the server has just signed in.
  Future<void> _enterAs(String id) async {
    if (state case SignedIn(:final account) || GettingReady(:final account)) {
      if (account.id != id) {
        await _leave(account);
        await _enter(id);
      }
    } else {
      await _enter(id);
    }
    _accepted = null;
  }

  Future<void> _enter(String id) async {
    final db = await _files.open(id, _build);
    final server = SyncServer(await _session.start(), id);
    final synchronizer = Synchronizer(db, server, _reporter);
    // Asked before the synchronization starts, which would answer otherwise.
    final complete = await synchronizer.isComplete();
    final account = OpenAccount(
      id: id,
      db: db,
      sync: SyncCubit(
        synchronizer: synchronizer,
        server: server,
        session: _session,
        reporter: _reporter,
      ),
    );
    if (!complete) {
      // Before any wait, so that the end of the first round is not missed.
      _arriving = account.sync.stream
          .where((sync) => sync.stage == SyncStage.upToDate)
          .listen((_) => unawaited(_arrived(account)));
    }
    await _settings.change(
      (s) =>
          s.copyWith(accountId: id, signedInBefore: true, endedByServer: false),
    );
    if (complete) {
      await _signedIn(account);
    } else {
      emit(GettingReady(account));
    }
  }

  Future<void> _arrived(OpenAccount account) => _alone(() async {
    if (isClosed) return;
    if (state case GettingReady(account: final waiting)
        when identical(waiting, account)) {
      try {
        await _signedIn(account);
        unawaited(_arriving?.cancel());
      } on Object catch (e, stack) {
        // The next round tries again.
        _reporter.report(e, stack);
      }
    }
  });

  /// The language of the account is the one of the app. An account without one
  /// takes what was chosen on this device.
  Future<void> _signedIn(OpenAccount account) async {
    final saved = await account.settings.language.first;
    final chosen = _settings.state.language;
    if (saved != null) {
      await _settings.change((s) => s.copyWith(language: saved));
    } else if (chosen != null) {
      await account.settings.setLanguage(chosen);
    }
    _language = account.settings.language.listen(
      (language) => _settings.change((s) => s.copyWith(language: language)),
    );
    emit(SignedIn(account));
  }

  Future<void> _leave(OpenAccount account, {bool byServer = false}) async {
    unawaited(_arriving?.cancel());
    unawaited(_language?.cancel());
    emit(const SignedOut());
    try {
      await _settings.change(
        (s) => s.copyWith(
          accountId: null,
          language: null,
          endedByServer: byServer,
        ),
      );
    } finally {
      await account.close();
    }
  }

  @override
  Future<void> close() async {
    await _ends.cancel();
    await _arriving?.cancel();
    await _language?.cancel();
    return super.close();
  }

  /// One at a time, so that an account is never opened twice.
  Future<T> _alone<T>(Future<T> Function() work) {
    final done = _last.then((_) => work());
    _last = done.then((_) {}, onError: (_) {});
    return done;
  }
}
