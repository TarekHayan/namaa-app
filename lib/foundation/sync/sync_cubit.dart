import 'dart:async';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namaa/foundation/errors/error_reporter.dart';
import 'package:namaa/foundation/failure.dart';
import 'package:namaa/foundation/sync/sync_server.dart';
import 'package:namaa/foundation/sync/synchronizer.dart';

enum SyncStage {
  /// This device and the server have the same.
  upToDate,
  working,

  /// The server cannot be reached. It is tried again by itself.
  waiting,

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
    required this._db,
    required this._accountId,
    required this._synchronizer,
    required this._server,
    required this._session,
    required this._reporter,
    this._pace = const SyncPace(),
  }) : super((stage: SyncStage.working, unsent: 0)) {
    _app = AppLifecycleListener(onShow: () => _in(Duration.zero));
    _sessionChanges = _session.changes.listen((_) => _check());
    _edits = _watchEdits();
    unawaited(_begin());
  }

  final GeneratedDatabase _db;
  final String _accountId;
  final Synchronizer _synchronizer;
  final SyncServer _server;
  final SyncSession _session;
  final ErrorReporter _reporter;
  final SyncPace _pace;

  late final AppLifecycleListener _app;
  late final StreamSubscription<void> _sessionChanges;
  late final StreamSubscription<(int, int)> _edits;
  StreamSubscription<ServerNews>? _news;
  bool _hears = false;

  /// What the server told about and may not have been read yet.
  final _told = <String, int?>{};

  final _time = Stopwatch()..start();
  Timer? _next;
  Duration _nextAt = Duration.zero;
  Future<void>? _round;
  bool _again = false;

  int _failures = 0;
  bool _renewed = false;
  String? _reported;
  bool _over = false;

  /// Whether the server knows this device as the account.
  bool get _isKnown => !_over && _session.accountId == _accountId;

  Future<void> _begin() async {
    try {
      await _synchronizer.retryRefused();
    } on Object catch (e, stack) {
      if (!_over) _reporter.report(e, stack);
    }
    _check();
  }

  StreamSubscription<(int, int)> _watchEdits() => _db
      .customSelect(
        'select count(distinct kind || id) as unsent, '
        'count(*) filter (where refused is null) as ready from outbox',
        readsFrom: {
          _db.allTables.firstWhere((t) => t.actualTableName == 'outbox'),
        },
      )
      .map((row) => (row.read<int>('unsent'), row.read<int>('ready')))
      .watchSingle()
      .listen((counts) {
        final (unsent, ready) = counts;
        emit((stage: state.stage, unsent: unsent));
        if (ready > 0) _in(_pace.afterEdit);
      });

  void _check() {
    if (_over) return;
    if (!_isKnown) {
      unawaited(_news?.cancel());
      _news = null;
      _hears = false;
      _next?.cancel();
      _next = null;
      emit((stage: SyncStage.signInAgain, unsent: state.unsent));
    } else if (_news == null) {
      _news = _server.news(_accountId).listen(_hear);
      _in(Duration.zero);
    }
  }

  void _hear(ServerNews news) {
    switch (news) {
      case Connected():
        _hears = true;
        // Something may have changed while nobody listened.
        _in(Duration.zero);
      case Disconnected():
        _hears = false;
        _in(_pace.longest);
      case ScopeChanged(:final scope, :final version):
        final before = _told.containsKey(scope) ? _told[scope] : 0;
        _told[scope] = before == null || version == null
            ? null
            : max(before, version);
        if (_round == null) unawaited(_compare().onError(_failed));
    }
  }

  /// Reads only when the server told something new. The answer of a push has
  /// already brought what this device changed itself.
  Future<void> _compare() async {
    if (_told.isEmpty) return;
    final told = {..._told};
    _told.clear();
    final read = {
      for (final row
          in await _db.customSelect('select id, cursor from sync_scopes').get())
        row.read<String>('id'): row.read<int>('cursor'),
    };
    final isNew = told.entries.any((entry) {
      final version = entry.value, cursor = read[entry.key];
      return version == null || cursor == null || cursor < version;
    });
    if (isNew) _in(Duration.zero);
  }

  /// Synchronizes at once, for a user who does not want to wait.
  Future<void> now() {
    _emit(SyncStage.working);
    return _go();
  }

  /// The next round begins in [wait], or sooner when one was planned sooner.
  void _in(Duration wait) {
    if (!_isKnown) return;
    final at = _time.elapsed + wait;
    if (_next != null && at >= _nextAt) return;
    _next?.cancel();
    _nextAt = at;
    _next = Timer(wait, _go);
  }

  /// One round at a time. Who asks during a round gets another one after it.
  Future<void> _go() {
    _next?.cancel();
    _next = null;
    if (_round case final round?) {
      _again = true;
      return round;
    }
    return _round = _rounds();
  }

  Future<void> _rounds() async {
    try {
      do {
        _again = false;
        await _run();
      } while (_again);
    } finally {
      _round = null;
    }
  }

  Future<void> _run() async {
    if (!_isKnown) return;
    // While the server cannot be reached, a try that fails changes nothing.
    if (state.stage != SyncStage.waiting) _emit(SyncStage.working);
    try {
      await _synchronizer.run();
      _failures = 0;
      _renewed = false;
      _reported = null;
      _emit(SyncStage.upToDate);
      await _compare();
      if (!_hears) _in(_pace.longest);
    } on Object catch (e, stack) {
      await _failed(e, stack);
    }
  }

  Future<void> _failed(Object error, StackTrace stack) async {
    if (_over) return;
    switch (Failure.of(error)) {
      case Failure.offline:
        break;
      case Failure.signInAgain || Failure.notAllowed when !_renewed:
        // A device whose clock is behind does not know that its session is old.
        try {
          await _session.renew();
          _renewed = true;
          _again = true;
          return;
        } on Object {
          // [_check] hears of a session that has ended.
        }
      case _ when _reported != '$error':
        _reported = '$error';
        _reporter.report(error, stack);
      case _:
        break;
    }
    _emit(SyncStage.waiting);
    final wait = _pace.afterFailure * pow(2, min(_failures++, 20));
    _in(wait < _pace.longest ? wait : _pace.longest);
  }

  void _emit(SyncStage stage) {
    if (_isKnown) emit((stage: stage, unsent: state.unsent));
  }

  /// A round that waits for the server is left to itself.
  @override
  Future<void> close() async {
    if (_over) return;
    _over = true;
    _app.dispose();
    _next?.cancel();
    unawaited(_news?.cancel());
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
}
