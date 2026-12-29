import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/core/sign_in/potted_plant.dart';
import 'package:namaa/core/sign_in/stage/account_plan.dart';
import 'package:namaa/core/welcome/stage/welcome_words.dart';
import 'package:namaa/foundation/account/open_account.dart';
import 'package:namaa/foundation/connection_watch.dart';
import 'package:namaa/foundation/sync/sync_cubit.dart';
import 'package:namaa/l10n/namaa_strings.dart';

/// How the page came to wait for the account.
enum ReadyWay {
  /// The app started here.
  start,

  /// The drop of a code flies into the pot.
  code,

  /// The pot travels here from signing in.
  signIn,
}

/// What is said under the plant.
enum ReadyGroup { ready, offline, failed }

/// The wait for the data of an account: what to say, when the loader runs, and
/// when the app opens.
class ReadyWait extends ChangeNotifier {
  ReadyWait(
    ReadyWay way, {
    required this.account,
    required this.still,
    required this.onStopped,
    required this.onOpen,
  }) {
    final (words, arrives, loads) = switch (way) {
      _ when still => (0.0, 0.0, 0.0),
      ReadyWay.start => (0.0, 0.0, 0.0),
      ReadyWay.code => (
        PlantDrop.lands,
        PlantDrop.lands + PlantArrival.squash,
        _afterDrop - _rest,
      ),
      ReadyWay.signIn => (
        0.0,
        NamaaMotion.calmEnter.inMilliseconds.toDouble(),
        _afterTravel - _rest,
      ),
    };
    _arrived = arrives == 0;
    _due = loading = loads == 0;
    _after(words, () {
      _speaks = true;
      _say();
    });
    if (!_arrived) {
      _after(arrives, () {
        _arrived = true;
        _say();
        if (_opening) _open();
      });
    }
    if (!_due) _after(loads, _load);
    final account = this.account;
    if (account == null) return;
    _stage = account.sync.state.stage;
    _sync = account.sync.stream.listen((sync) {
      _stage = sync.stage;
      _say();
    });
    _net = ConnectionWatch((online) {
      if (online && group == ReadyGroup.offline) tryNow();
    });
    unawaited(_net!.follow());
  }

  /// From when the drop leaves, and from when the pot starts to travel, until
  /// the loader begins, in milliseconds.
  static const double _afterDrop = 1500, _afterTravel = 900;

  /// The plant comes to rest before the loader takes its place.
  static final double _rest = NamaaMotion.fastExit.inMilliseconds.toDouble();

  /// Null when the data had arrived already.
  final OpenAccount? account;
  final bool still;

  /// The wait has stopped: there is no internet, or something went wrong.
  final VoidCallback onStopped;
  final VoidCallback onOpen;

  /// Null until the first words.
  ReadyGroup? group;
  bool loading = false;

  bool get stopped => group != null && group != ReadyGroup.ready;

  SyncStage _stage = SyncStage.working;
  StreamSubscription<SyncState>? _sync;
  ConnectionWatch? _net;
  final _timers = <Timer>[];
  Timer? _loading;
  bool _speaks = false;

  /// The motion that brought the page here has ended.
  bool _arrived = false;

  /// The time of the loader has come.
  bool _due = false;
  bool _opening = false;
  bool _opened = false;

  void _after(double ms, VoidCallback then) =>
      _timers.add(Timer(Duration(milliseconds: ms.round()), then));

  void _load() {
    _due = true;
    loading = !stopped;
    notifyListeners();
  }

  void _say() {
    if (!_speaks) return;
    var next = switch (_stage) {
      SyncStage.working || SyncStage.upToDate => ReadyGroup.ready,
      SyncStage.waiting => ReadyGroup.offline,
      // An account that the server has closed is closed by the sign out.
      SyncStage.failing || SyncStage.signInAgain => ReadyGroup.failed,
    };
    // Trouble waits until the page has arrived.
    if (!_arrived) next = ReadyGroup.ready;
    if (next == group) return;
    final was = stopped;
    group = next;
    if (stopped) {
      _loading?.cancel();
      loading = false;
      if (!was) onStopped();
    } else if (was) {
      // The plant grows whole again, and then the loader begins as before.
      _due = still;
      loading = still;
      if (!still) {
        _loading = Timer(
          Duration(milliseconds: (_afterTravel - _rest).round()),
          _load,
        );
      }
    } else {
      loading = _due;
    }
    notifyListeners();
  }

  void tryNow() => unawaited(account?.sync.tryNow());

  /// The data is here: the app opens as soon as the page has arrived.
  void arrived() {
    _opening = true;
    if (_arrived) _open();
  }

  void _open() {
    if (_opened) return;
    _opened = true;
    onOpen();
  }

  @override
  void dispose() {
    for (final timer in _timers) {
      timer.cancel();
    }
    _loading?.cancel();
    unawaited(_sync?.cancel());
    _net?.close();
    super.dispose();
  }
}

/// The three things that can be said under the plant, one over the other, so
/// that the plant stays where it is.
class ReadyWords extends StatelessWidget {
  const ReadyWords({
    super.key,
    required this.wait,
    required this.plan,
    required this.onSignOut,
  });

  final ReadyWait wait;
  final AccountPlan plan;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final strings = NamaaStrings.of(context);
    return ListenableBuilder(
      listenable: wait,
      builder: (context, _) => Padding(
        padding: const EdgeInsets.only(top: NamaaSpace.s4),
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            _group(
              context,
              ReadyGroup.ready,
              strings.readyTitle,
              strings.readyText,
            ),
            _group(
              context,
              ReadyGroup.offline,
              strings.readyOfflineTitle,
              strings.readyOfflineText,
              again: strings.readyOfflineTry,
            ),
            _group(
              context,
              ReadyGroup.failed,
              strings.readyFailedTitle,
              strings.readyFailedText,
              again: strings.readyFailedTry,
            ),
          ],
        ),
      ),
    );
  }

  Widget _group(
    BuildContext context,
    ReadyGroup group,
    String title,
    String sentence, {
    String? again,
  }) {
    final shown = wait.group == group;
    final colors = NamaaColors.of(context);
    final buttons = [
      if (again != null) ...[
        NamaaButton(
          key: Key('ready_again_${group.name}'),
          label: again,
          onPressed: wait.tryNow,
          style: plan.readyButton,
        ),
        NamaaButton(
          key: Key('ready_out_${group.name}'),
          label: NamaaStrings.of(context).signOutButton,
          kind: NamaaButtonKind.secondary,
          onPressed: onSignOut,
          style: plan.readyButton,
        ),
      ],
    ];
    return ExcludeFocus(
      excluding: !shown,
      child: ExcludeSemantics(
        excluding: !shown,
        child: IgnorePointer(
          ignoring: !shown,
          child: WelcomeRise(
            shown: shown,
            by: 8,
            wait: 120,
            child: Column(
              key: Key('ready_${group.name}'),
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  container: true,
                  liveRegion: shown,
                  child: Column(
                    children: [
                      Text(
                        title,
                        key: Key('ready_title_${group.name}'),
                        textAlign: TextAlign.center,
                        style: plan.title.copyWith(color: colors.text),
                      ),
                      const SizedBox(height: NamaaSpace.s1),
                      Text(
                        sentence,
                        key: Key('ready_text_${group.name}'),
                        textAlign: TextAlign.center,
                        style: plan.sentence.copyWith(color: colors.text2),
                      ),
                    ],
                  ),
                ),
                if (buttons.isNotEmpty) ...[
                  const SizedBox(height: NamaaSpace.s4),
                  plan.mobile
                      ? Column(spacing: NamaaSpace.s2, children: buttons)
                      : Wrap(
                          alignment: WrapAlignment.center,
                          spacing: NamaaSpace.s2,
                          runSpacing: NamaaSpace.s2,
                          children: buttons,
                        ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
