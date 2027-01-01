import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namaa/foundation/account/about_user.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/account/browser_return.dart';
import 'package:namaa/foundation/account/google_window.dart';
import 'package:namaa/foundation/account/leaked_passwords.dart';
import 'package:namaa/foundation/account/open_account.dart';
import 'package:namaa/foundation/account/plain_email.dart';
import 'package:namaa/foundation/account/sent_codes.dart';
import 'package:namaa/foundation/account/server_session.dart';
import 'package:namaa/foundation/account/sign_in_problem.dart';
import 'package:namaa/foundation/database/account_files.dart';
import 'package:namaa/foundation/errors/error_reporter.dart';
import 'package:namaa/foundation/first_of.dart';
import 'package:namaa/foundation/settings/device_settings_cubit.dart';
import 'package:namaa/foundation/sync/sync_cubit.dart';
import 'package:namaa/foundation/sync/sync_server.dart';
import 'package:namaa/foundation/sync/synchronizer.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthException, AuthSessionMissingException;
import 'package:url_launcher/url_launcher.dart';

/// Makes the database of an account out of its file. It lists the tables of
/// the Sections, which the foundation does not know.
typedef BuildDatabase = GeneratedDatabase Function(QueryExecutor file);

/// Opens a page in the browser of the device. False when it did not open.
typedef OpenBrowser = Future<bool> Function(Uri page);

Future<bool> _openOutside(Uri page) =>
    launchUrl(page, mode: LaunchMode.externalApplication);

final _googleWindow = GoogleWindow();

/// How signing in with Google came out.
sealed class GoogleAnswer {
  const GoogleAnswer();
}

/// The account is opening.
class GoogleWorked extends GoogleAnswer {
  const GoogleWorked();
}

/// The person gave it up, here or at Google.
class GoogleCancelled extends GoogleAnswer {
  const GoogleCancelled();
}

class GoogleFailed extends GoogleAnswer {
  const GoogleFailed(this.problem);

  final SignInProblem problem;
}

/// One try to sign in through the browser.
class _Trip {
  BrowserReturn? back;
  Uri? page;
  bool cancelled = false;

  /// The account is opening, so it is too late to cancel.
  bool entering = false;

  void cancel() {
    cancelled = true;
    unawaited(back?.close());
  }
}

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
    this._openBrowser = _openOutside,
    AskGoogle? askGoogle,
  }) : _askGoogle = askGoogle ?? _googleWindow.ask,
       super(const AccountOpening()) {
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
  final OpenBrowser _openBrowser;
  final AskGoogle _askGoogle;
  _Trip? _trip;

  /// The try through Google's window that is under way.
  Future<GoogleAnswer>? _window;

  /// A screen reads from it how long the wait for the next code is.
  final SentCodes codes;

  /// The code that the server has taken, while its account is not open yet. A
  /// code works once, so a try that fails later goes on from here.
  ({CodeKind kind, String email})? _accepted;

  StreamSubscription<String?>? _language;

  /// Waits for an account to say who the user is.
  StreamSubscription<AboutUser>? _answers;
  late final StreamSubscription<void> _ends;

  /// Waits for the data of an account that is getting ready.
  StreamSubscription<void>? _arriving;
  Future<void> _last = Future.value();

  /// Tells the reporter of the app, for a part that is given only this cubit.
  void report(Object error, StackTrace stack) => _reporter.report(error, stack);

  /// Opens the account that was open last.
  Future<void> open() => _alone(() async {
    if (state is AccountHere) return;
    final id = _settings.state.accountId;
    if (id == null) {
      final saved = _settings.state;
      emit(
        SignedOut(
          byServer: saved.endedByServer,
          usedBefore: saved.signedInBefore,
        ),
      );
      // The app may have been closed in the middle of signing out.
      return _session.signOut();
    }
    try {
      await _session.start();
      // The app may have been closed while the server was signing it out.
      if (_session.isGone) {
        final saved = _settings.change(
          (s) => s.copyWith(accountId: null, endedByServer: true),
        );
        emit(const SignedOut(byServer: true, usedBefore: true));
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

  /// Signs in with Google through the browser, which shows [page] once it is
  /// back. The wait for the browser holds up nothing else, since it can take
  /// minutes. Only its page is asked for after what is under way.
  Future<GoogleAnswer> signInWithGoogleInBrowser(ReturnPage page) async {
    _trip?.cancel();
    final trip = _trip = _Trip();
    try {
      final back = trip.back = await BrowserReturn.listen(page);
      if (trip.cancelled) return const GoogleCancelled();
      // After what a given up try still does: it deletes what the page keeps.
      final address = await _alone(
        () async =>
            trip.cancelled ? null : await _session.googlePage(back.address),
      );
      if (address == null || trip.cancelled) return const GoogleCancelled();
      trip.page = address;
      if (!await _show(address)) {
        return trip.cancelled
            ? const GoogleCancelled()
            : const GoogleFailed(SignInProblem.unexpected);
      }
      final code = await back.code;
      if (code == null || trip.cancelled) return const GoogleCancelled();
      final problem = await _attempt(() async {
        if (trip.cancelled) return;
        final id = await _session.takeCode(code);
        // Given up while the code was taken: nobody stays signed in.
        if (trip.cancelled) return _session.signOut();
        trip.entering = true;
        await _enterAs(id);
      });
      if (trip.cancelled) return const GoogleCancelled();
      return problem == null ? const GoogleWorked() : GoogleFailed(problem);
    } on Object catch (e, stack) {
      if (trip.cancelled) return const GoogleCancelled();
      return _googleFailed(e, stack);
    } finally {
      unawaited(trip.back?.close());
      if (identical(_trip, trip)) _trip = null;
    }
  }

  /// Signs in with Google through its own window over the app. The wait for
  /// the window holds up nothing else. While one is open, asking again gives
  /// the answer of that one. [onChosen] is called once the person has chosen
  /// an account there, and the server is asked next.
  Future<GoogleAnswer> signInWithGoogleInWindow({void Function()? onChosen}) =>
      _window ??= _throughWindow(onChosen).whenComplete(() => _window = null);

  Future<GoogleAnswer> _throughWindow(void Function()? onChosen) async {
    try {
      final token = await _askGoogle();
      if (token == null) return const GoogleCancelled();
      onChosen?.call();
      var entered = false;
      final problem = await _attempt(() async {
        // Nothing opens once the app has closed, or somebody else got in.
        if (isClosed || state is AccountHere) return;
        final id = await _session.takeToken(token.idToken, token.nonce);
        if (isClosed) return _session.signOut();
        await _enterAs(id);
        entered = true;
      });
      if (problem != null) return GoogleFailed(problem);
      return entered ? const GoogleWorked() : const GoogleCancelled();
    } on Object catch (e, stack) {
      return _googleFailed(e, stack);
    }
  }

  GoogleFailed _googleFailed(Object e, StackTrace stack) {
    final problem = SignInProblem.of(e);
    if (problem == SignInProblem.unexpected) _reporter.report(e, stack);
    return GoogleFailed(problem);
  }

  /// Opens the same page of Google once more. False when it did not open.
  Future<bool> openGoogleAgain() async {
    final page = _trip?.page;
    return page == null || await _show(page);
  }

  /// Gives up signing in with Google. False when it is too late for that.
  bool cancelGoogle() {
    final trip = _trip;
    if (trip == null) return true;
    if (trip.entering) return false;
    trip.cancel();
    return true;
  }

  Future<bool> _show(Uri page) async {
    try {
      if (await _openBrowser(page)) return true;
      _reporter.report(StateError('no browser opened'), StackTrace.current);
    } on Object catch (e, stack) {
      _reporter.report(e, stack);
    }
    return false;
  }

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

  /// Chooses the language of the app, and of the account when one is open. A
  /// choice made while nobody is signed in stays the one of this device.
  Future<void> chooseLanguage(String language) async {
    // Decided now, and not in turn: a sign-in under way must not take the
    // choice to an account which has a language.
    final account = switch (state) {
      AccountHere(:final account) => account,
      _ => null,
    };
    final onDevice = _settings.change((s) => s.copyWith(language: language));
    try {
      await account?.settings.setLanguage(language);
    } on Object catch (e, stack) {
      _reporter.report(e, stack);
    }
    await onDevice;
  }

  /// Closes the account on this device. What was not sent stays in its file and
  /// goes out when the account signs in here again.
  Future<void> signOut() => _alone(() async {
    if (state case AccountHere(:final account)) {
      await _leave(account);
      _accepted = null;
      await _session.signOut();
    }
  });

  Future<void> _endedByServer() async {
    // Somebody may have signed in again meanwhile.
    if (_session.accountId != null) return;
    if (state case AccountHere(:final account)) {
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
      _accepted = (kind: kind, email: plainEmail(email));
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
      _accepted == (kind: kind, email: plainEmail(email)) &&
      plainEmail(_session.email ?? '') == plainEmail(email);

  /// Opens the account that the server has just signed in.
  Future<void> _enterAs(String id) async {
    if (state case AccountHere(:final account)) {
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
      _arriving = account.sync.rounds.listen(
        (_) => unawaited(_arrived(account)),
      );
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

  /// The data of the account is here. Its language is the one of the app. An
  /// account without one takes the one of this device: chosen here, or the last
  /// one used here. The app opens if it has said who the user is.
  Future<void> _signedIn(OpenAccount account) async {
    // First, so that nothing is left listening when it fails.
    final about = await firstOf(account.settings.about);
    final saved = await account.settings.language.first;
    final chosen = _settings.state.language;
    if (saved != null) {
      await _settings.change((s) => s.copyWith(language: saved));
    } else if (chosen != null) {
      await account.settings.setLanguage(chosen);
    }
    // Having none is told late, and would undo a choice made just now.
    _language = account.settings.language
        .skipWhile((language) => language == null)
        .listen(
          (language) => _settings.change((s) => s.copyWith(language: language)),
        );
    if (about.onboarded) {
      emit(SignedIn(account, about: about));
      return;
    }
    emit(Onboarding(account, googleName: _session.fullName, about: about));
    // Saved here, or arrived from another device.
    _answers = account.settings.about.listen((about) {
      if (!about.onboarded) return;
      unawaited(_alone(() async => _answered(account, about)));
    }, onError: (Object e, StackTrace stack) => _reporter.report(e, stack));
  }

  void _answered(OpenAccount account, AboutUser about) {
    if (isClosed) return;
    if (state case Onboarding(account: final asked)
        when identical(asked, account)) {
      unawaited(_answers?.cancel());
      emit(SignedIn(account, about: about));
    }
  }

  Future<void> _leave(OpenAccount account, {bool byServer = false}) async {
    unawaited(_arriving?.cancel());
    unawaited(_language?.cancel());
    unawaited(_answers?.cancel());
    emit(SignedOut(byServer: byServer, usedBefore: true));
    try {
      await _settings.change(
        (s) => s.copyWith(accountId: null, endedByServer: byServer),
      );
    } finally {
      await account.close();
    }
  }

  @override
  Future<void> close() async {
    _trip?.cancel();
    await _ends.cancel();
    await _arriving?.cancel();
    await _language?.cancel();
    unawaited(_answers?.cancel());
    return super.close();
  }

  /// One at a time, so that an account is never opened twice.
  Future<T> _alone<T>(Future<T> Function() work) {
    final done = _last.then((_) => work());
    _last = done.then((_) {}, onError: (_) {});
    return done;
  }
}
