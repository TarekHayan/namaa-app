import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/sync/sync_cubit.dart';

enum SignOutPhase {
  /// The question waits for an answer.
  asking,

  /// What was not sent goes out first. It can still be stopped.
  saving,

  /// Everything went out, and it says so.
  saved,

  /// The plant falls asleep.
  leaving,

  /// The account is being closed.
  gone,
}

/// What the question says.
enum SignOutLine { allHere, savesFirst, saving, savingOnly, offline, allSaved }

/// [count] is what is not sent, as it is shown. [drops] goes up with each drop
/// that is to fall, and [returns] each time the saving gives up.
typedef SignOutState = ({
  SignOutPhase phase,
  SignOutLine line,
  int count,
  int drops,
  int returns,
});

/// The question before signing out of the open account.
class SignOutCubit extends Cubit<SignOutState> {
  SignOutCubit(this._sync, this._account)
    : super((
        phase: SignOutPhase.asking,
        line: _lineOf(_sync.state),
        count: _sync.state.unsent,
        drops: 0,
        returns: 0,
      )) {
    _changes = _sync.stream.listen(_follow);
  }

  final SyncCubit _sync;
  final AccountCubit _account;
  late final StreamSubscription<SyncState> _changes;

  /// Up to this many, each number stays long enough to be read.
  static const int _few = 3;

  Timer? _holds;
  Timer? _drop;
  Timer? _next;
  bool _still = false;

  /// Few things were unsent when the saving began, or only one.
  bool _small = false;
  bool _only = false;

  /// The server cannot be reached, or did not take what was sent.
  bool _failed = false;

  /// A saving has given up: from here on it leaves at once.
  bool _gaveUp = false;

  static bool _reaches(SyncStage stage) =>
      stage == SyncStage.working || stage == SyncStage.upToDate;

  static SignOutLine _lineOf(SyncState sync) => sync.unsent == 0
      ? SignOutLine.allHere
      : _reaches(sync.stage)
      ? SignOutLine.savesFirst
      : SignOutLine.offline;

  /// "Sign out" was pressed. [still] without motion.
  void confirm({required bool still}) {
    if (state.phase != SignOutPhase.asking) return;
    _still = still;
    state.line == SignOutLine.savesFirst ? _save() : _leave();
  }

  void _save() {
    final count = state.count;
    _small = count <= _few;
    _only = count == 1;
    _failed = false;
    _show(count);
    if (_small) {
      _hold();
      _drop = Timer(NamaaTiming.dropLeaves, _pour);
    } else {
      _drop = Timer(NamaaTiming.dropLeaves, () {
        _pour();
        _drop = Timer.periodic(NamaaTiming.numberStays, (_) => _pour());
      });
    }
    unawaited(_sync.tryNow());
  }

  void _show(int count) => _say(
    SignOutPhase.saving,
    _only && count == 1 ? SignOutLine.savingOnly : SignOutLine.saving,
    count,
  );

  void _say(SignOutPhase phase, SignOutLine line, int count) => emit((
    phase: phase,
    line: line,
    count: count,
    drops: state.drops,
    returns: state.returns,
  ));

  void _pour() => emit((
    phase: state.phase,
    line: state.line,
    count: state.count,
    drops: state.drops + 1,
    returns: state.returns,
  ));

  void _hold() => _holds = Timer(NamaaTiming.numberStays, () {
    _holds = null;
    _step();
  });

  void _follow(SyncState sync) {
    switch (state.phase) {
      case SignOutPhase.asking:
        _say(
          SignOutPhase.asking,
          _gaveUp && sync.unsent > 0 ? SignOutLine.offline : _lineOf(sync),
          sync.unsent,
        );
      case SignOutPhase.saving:
        if (!_reaches(sync.stage)) _failed = true;
        _step();
        if (sync.stage == SyncStage.upToDate && sync.unsent > 0) {
          unawaited(_lookRefused());
        }
      case SignOutPhase.saved || SignOutPhase.leaving || SignOutPhase.gone:
    }
  }

  /// A round has ended and something is left: the count may be on its way, or
  /// the server did not take it.
  Future<void> _lookRefused() async {
    final refused = await _sync.isRefused();
    if (!refused || isClosed || state.phase != SignOutPhase.saving) return;
    _failed = true;
    _step();
  }

  /// Brings what is shown closer to what is left.
  void _step() {
    if (state.phase != SignOutPhase.saving || _holds != null) {
      // A number that must be read first. New edits show at once.
      if (state.phase == SignOutPhase.saving &&
          _sync.state.unsent > state.count) {
        _show(_sync.state.unsent);
      }
      return;
    }
    final left = _sync.state.unsent;
    var shown = state.count;
    if (!_small) {
      shown = left;
    } else if (left < shown) {
      shown--;
    } else {
      shown = left;
    }
    if (shown == 0) return _allSaved();
    if (shown != state.count) {
      final fell = shown < state.count;
      _show(shown);
      if (_small && fell) {
        _hold();
        _drop = Timer(NamaaTiming.dropLeaves, _pour);
        return;
      }
    }
    if (_failed) _giveUp();
  }

  void _giveUp() {
    _cancel();
    _gaveUp = true;
    emit((
      phase: SignOutPhase.asking,
      line: SignOutLine.offline,
      count: _sync.state.unsent,
      drops: state.drops,
      returns: state.returns + 1,
    ));
  }

  void _allSaved() {
    _cancel();
    _say(SignOutPhase.saved, SignOutLine.allSaved, 0);
    _next = Timer(NamaaTiming.dialogDone, _leave);
  }

  void _leave() {
    _say(SignOutPhase.leaving, state.line, state.count);
    void go() {
      _say(SignOutPhase.gone, state.line, state.count);
      unawaited(_account.signOut());
    }

    if (_still) return go();
    _next = Timer(NamaaTiming.fallsAsleep, go);
  }

  void _cancel() {
    _holds?.cancel();
    _holds = null;
    _drop?.cancel();
    _next?.cancel();
  }

  @override
  Future<void> close() async {
    _cancel();
    unawaited(_changes.cancel());
    return super.close();
  }
}
