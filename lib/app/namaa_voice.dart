import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namaa/foundation/account/about_user.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/account/open_account.dart';

/// Whom the app speaks to: a man, a woman, or nobody yet, which is null and
/// gives the usual words.
class NamaaVoice extends Cubit<Gender?> {
  NamaaVoice(AccountCubit accounts) : super(null) {
    _states = accounts.stream.listen(_heard);
    _heard(accounts.state);
  }

  late final StreamSubscription<AccountState> _states;
  StreamSubscription<AboutUser>? _about;
  OpenAccount? _account;

  /// What the account has saved, as last heard.
  Gender? _saved;

  /// The choice of the steps, before it is saved. A saved gender that arrives
  /// or changes later takes its place. Without an open account it does nothing.
  void choose(Gender? gender) {
    if (_account != null) emit(gender);
  }

  void _heard(AccountState state) {
    final (account, about) = switch (state) {
      AccountWithData(:final account, :final about) => (account, about),
      AccountOpening() ||
      AccountFailed() ||
      SignedOut() ||
      GettingReady() => (null, const AboutUser()),
    };
    if (identical(account, _account)) return;
    unawaited(_about?.cancel());
    _account = account;
    // From what was read with the account, so the first words are already its.
    emit(_saved = about.gender);
    _about = account?.settings.about.listen((about) {
      if (about.gender == _saved) return;
      emit(_saved = about.gender);
    });
  }

  @override
  Future<void> close() async {
    await _states.cancel();
    await _about?.cancel();
    return super.close();
  }
}
