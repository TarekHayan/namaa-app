import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:injectable/injectable.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/launch_page.dart';
import 'package:namaa/app/navigation/account_failed_page.dart';
import 'package:namaa/app/navigation/account_places.dart';
import 'package:namaa/app/navigation/missing_page.dart';
import 'package:namaa/app/navigation/placeholder_page.dart';
import 'package:namaa/app/theme/identity_tokens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/account_state.dart';

abstract final class NamaaRoutes {
  static const launch = '/launch';
  static const accountFailed = '/account-failed';
  static const signIn = '/sign-in';
  static const home = '/';
}

@module
abstract class NavigationModule {
  @lazySingleton
  GoRouter router(AccountCubit account) => namaaRouter(account);
}

/// Every place of the app. Who uses the app decides which of them open.
GoRouter namaaRouter(
  AccountCubit account, {
  Widget signIn = const PlaceholderPage(),
  Widget home = const PlaceholderPage(),
}) {
  var launched = false;
  late final GoRouter router;
  return router = GoRouter(
    initialLocation: NamaaRoutes.launch,
    refreshListenable: _AccountChanges(account),
    redirect: (context, state) {
      const outside = {
        NamaaRoutes.launch,
        NamaaRoutes.accountFailed,
        NamaaRoutes.signIn,
      };
      return switch (account.state) {
        _ when !launched => NamaaRoutes.launch,
        AccountOpening() => NamaaRoutes.launch,
        AccountFailed() => NamaaRoutes.accountFailed,
        SignedOut() => NamaaRoutes.signIn,
        SignedIn() =>
          outside.contains(state.matchedLocation) ? NamaaRoutes.home : null,
      };
    },
    errorBuilder: (context, state) => const MissingPage(),
    routes: [
      GoRoute(
        path: NamaaRoutes.launch,
        builder: (context, state) => LaunchPage(
          onDone: () {
            launched = true;
            router.refresh();
          },
        ),
      ),
      GoRoute(
        path: NamaaRoutes.accountFailed,
        pageBuilder: (context, state) =>
            _fade(context, state, const AccountFailedPage()),
      ),
      GoRoute(
        path: NamaaRoutes.signIn,
        pageBuilder: (context, state) => _fade(context, state, signIn),
      ),
      ShellRoute(
        pageBuilder: (context, state, child) => _fade(
          context,
          state,
          AccountPlaces(
            account: () => (account.state as SignedIn).account,
            child: child,
          ),
        ),
        routes: [
          GoRoute(path: NamaaRoutes.home, builder: (context, state) => home),
        ],
      ),
    ],
  );
}

/// The first page comes over the resting mark of the launch.
Page<void> _fade(BuildContext context, GoRouterState state, Widget page) =>
    CustomTransitionPage(
      key: state.pageKey,
      transitionDuration: NamaaMotion.of(context, IdentityMotion.launchFade),
      transitionsBuilder: (context, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
      child: page,
    );

class _AccountChanges extends ChangeNotifier {
  _AccountChanges(AccountCubit account) {
    _changes = account.stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<AccountState> _changes;

  @override
  void dispose() {
    unawaited(_changes.cancel());
    super.dispose();
  }
}
