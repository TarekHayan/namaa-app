import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namaa/foundation/errors/error_reporter.dart';
import 'package:namaa/foundation/failure.dart';
import 'package:namaa/foundation/sync/sync_server.dart';
import 'package:namaa/foundation/sync/synchronizer.dart';

enum SyncStage {
  /// This device and the server have the same: nothing is unsent.
  upToDate,

  /// Something is on its way, or is about to be sent.
  working,

  /// The server did not take what is unsent, and nothing else is left to be
  /// sent. It is tried again at the next start of the app.
  refused,

  /// The server cannot be reached. It is tried again by itself.
  waiting,

  /// The server answers, but not as it should. It is tried again by itself.
  failing,

  /// The server does not know this device any more. Everything goes on here,
  /// and nothing is lost.
  signInAgain,
}

/// Where the synchronization stands. [unsent] counts the records that have
/// changes the server does not have yet.
typedef SyncState = ({SyncStage stage, int unsent});

/// How long the synchronization waits.
class SyncPace {
  const SyncPace({
    this.afterEdit = const Duration(seconds: 1),
    this.afterFailure = const Duration(seconds: 2),
    this.longest = const Duration(minutes: 5),
  });

  /// So that writing a word is not sent letter by letter.
  final Duration afterEdit;

  /// It doubles every time, up to [longest].
  final Duration afterFailure;
  final Duration longest;
}

/// Synchronizes the open account by itself: at the start, when the app comes
/// back, after an edit, when the server says that something changed, and again
/// after a failure.
class SyncCubit extends Cubit<SyncState> {
  SyncCubit({
    required this._synchronizer,
    required this._server,
    required this._session,
    required this._reporter,
    this._pace = const SyncPace(),
  }) : super((stage: SyncStage.working, unsent: 0)) {
    _app = AppLifecycleListener(onShow: () => _plan(Duration.zero));
    _sessionChanges = _session.changes.listen((_) => _check());
    _edits = _synchronizer.waiting.listen(_count);
    unawaited(_begin());
  }

  final Synchronizer _synchronizer;
  final SyncServer _server;
  final SyncSession _session;
  final ErrorReporter _reporter;
  final SyncPace _pace;

  late final AppLifecycleListener _app;
  late final StreamSubscription<void> _sessionChanges;
  late final StreamSubscription<void> _edits;
  final _rounds = StreamController<void>.broadcast();

  /// How the last round went. With what is unsent it makes the state.
  SyncStage _round = SyncStage.working;
  ({int unsent, int ready}) _left = (unsent: 0, ready: 0);

  StreamSubscription<ServerNews>? _news;
  bool _hears = false;

  /// What the server told about and may not have been read yet.
  final _told = <String, int?>{};

  final _time = Stopwatch()..start();
  Timer? _next;
  Duration _nextAt = Duration.zero;
  Future<void>? _running;
  bool _again = false;

  int _failures = 0;
  bool _renewed = false;
  String? _reported;
  bool _over = false;

  /// Whether the server knows this device as the account.
  bool get _isKnown => !_over && _session.accountId == _server.accountId;

  /// Speaks up each time all that the server has was read, also when something
  /// is still unsent.
  Stream<void> get rounds => _rounds.stream;

  Future<void> _begin() async {
    try {
      await _synchronizer.retryRefused();
    } on Object catch (e, stack) {
      if (!_over) _reporter.report(e, stack);
    }
    _check();
  }

  void _count(({int unsent, int ready}) waiting) {
    _left = waiting;
    _tell();
    if (waiting.ready > 0) _plan(_pace.afterEdit);
  }

  void _check() {
    if (_over) return;
    if (!_isKnown) {
      unawaited(_news?.cancel());
      _news = null;
      _hears = false;
      _next?.cancel();
      _next = null;
      _round = SyncStage.signInAgain;
      _tell();
    } else if (_news == null) {
      _news = _server.news().listen(_hear);
      _plan(Duration.zero);
    }
  }

  void _hear(ServerNews news) {
    switch (news) {
      case Connected():
        _hears = true;
        // Something may have changed while nobody listened.
        _plan(Duration.zero);
      case Disconnected():
        _hears = false;
        _plan(_pace.longest);
      case SessionEnded():
        // Asked at once: being told is not enough, only the refusal is.
        _plan(Duration.zero);
      case ScopeChanged(:final scope, :final version):
        final before = _told.containsKey(scope) ? _told[scope] : 0;
        _told[scope] = before == null || version == null
            ? null
            : max(before, version);
        if (_running == null) unawaited(_compare().onError(_failed));
    }
  }

  /// Reads only when the server told something new. The answer of a push has
  /// already brought what this device changed itself.
  Future<void> _compare() async {
    if (_told.isEmpty) return;
    final told = {..._told};
    _told.clear();
    if (await _synchronizer.isBehind(told)) _plan(Duration.zero);
  }

  /// Synchronizes at once, for who does not want to wait.
  Future<void> tryNow() {
    _emit(SyncStage.working);
    return _start();
  }

  /// The next round begins in [wait], or sooner when one was planned sooner.
  void _plan(Duration wait) {
    if (!_isKnown) return;
    final at = _time.elapsed + wait;
    if (_next != null && at >= _nextAt) return;
    _next?.cancel();
    _nextAt = at;
    _next = Timer(wait, _start);
  }

  /// One round at a time. Who asks during a round gets another one after it.
  Future<void> _start() {
    _next?.cancel();
    _next = null;
    if (_running case final running?) {
      _again = true;
      return running;
    }
    return _running = _repeat();
  }

  Future<void> _repeat() async {
    try {
      do {
        _again = false;
        await _synchronize();
      } while (_again);
    } finally {
      _running = null;
    }
  }

  Future<void> _synchronize() async {
    if (!_isKnown) return;
    // After a failure, a try that fails the same way changes nothing.
    if (_round != SyncStage.waiting && _round != SyncStage.failing) {
      _emit(SyncStage.working);
    }
    try {
      await _synchronizer.run();
      _failures = 0;
      _renewed = false;
      _reported = null;
      if (!_over) _rounds.add(null);
      _emit(SyncStage.upToDate);
      await _compare();
      if (!_hears) _plan(_pace.longest);
    } on Object catch (e, stack) {
      await _failed(e, stack);
    }
  }

  Future<void> _failed(Object error, StackTrace stack) async {
    if (!_isKnown) return;
    final failure = Failure.of(error);
    var unreachable = failure == Failure.offline;
    switch (failure) {
      case Failure.offline:
        break;
      case Failure.sessionEnded:
        // [_check] hears of it.
        await _session.end();
        return;
      case Failure.signInAgain || Failure.notAllowed when !_renewed:
        // A device whose clock is behind does not know that its session is old.
        try {
          await _session.renew();
          _renewed = true;
          _again = true;
          return;
        } on Object catch (e) {
          // [_check] hears of a session that has ended.
          unreachable = Failure.of(e) == Failure.offline;
        }
      case _ when _reported != '$error':
        _reported = '$error';
        _reporter.report(error, stack);
      case _:
        break;
    }
    _emit(unreachable ? SyncStage.waiting : SyncStage.failing);
    final wait = _pace.afterFailure * pow(2, min(_failures++, 20));
    _plan(wait < _pace.longest ? wait : _pace.longest);
  }

  void _emit(SyncStage stage) {
    if (!_isKnown) return;
    _round = stage;
    _tell();
  }

  /// A round that goes well may leave something behind. What was refused stays
  /// so during the next rounds, which do not send it.
  void _tell() => emit((
    stage: switch (_round) {
      SyncStage.upToDate || SyncStage.working when _left.unsent > 0 =>
        _left.ready > 0 ? SyncStage.working : SyncStage.refused,
      final stage => stage,
    },
    unsent: _left.unsent,
  ));

  /// A round that waits for the server is left to itself.
  @override
  Future<void> close() async {
    if (_over) return;
    _over = true;
    _app.dispose();
    _next?.cancel();
    unawaited(_news?.cancel());
    unawaited(_rounds.close());
    await _sessionChanges.cancel();
    await _edits.cancel();
    return super.close();
  }
}

/// What the synchronization has to know about the session.
abstract interface class SyncSession {
  /// The account the server takes this device for, or null.
  String? get accountId;

  /// Speaks up whenever [accountId] may be another.
  Stream<void> get changes;

  /// Asks for a new session, because the server does not take this one.
  Future<void> renew();

  /// Forgets the session, which the server has refused as ended.
  Future<void> end();
}
