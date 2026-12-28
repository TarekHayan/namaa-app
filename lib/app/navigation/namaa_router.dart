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
import 'package:namaa/app/widgets/namaa_spread.dart';
import 'package:namaa/core/welcome/welcome_page.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/settings/device_settings_cubit.dart';

abstract final class NamaaRoutes {
  static const launch = '/launch';
  static const welcome = '/welcome';
  static const accountFailed = '/account-failed';
  static const createAccount = '/create-account';
  static const signIn = '/sign-in';
  static const today = '/';
}

@module
abstract class NavigationModule {
  @lazySingleton
  GoRouter router(AccountCubit account, DeviceSettingsCubit settings) =>
      namaaRouter(account, settings);
}

/// Every place of the app. Who uses the app decides which of them open.
GoRouter namaaRouter(AccountCubit account, DeviceSettingsCubit settings) {
  // Nobody has used the app here and nobody has passed Welcome.
  bool isNew() =>
      !settings.state.welcomePassed && settings.state.accountId == null;
  // Welcome grows its own plant, so the launch does not grow one before it.
  var launched = isNew();
  late final GoRouter router;
  return router = GoRouter(
    initialLocation: NamaaRoutes.launch,
    refreshListenable: _AccountChanges(account),
    redirect: (context, state) {
      const outside = {
        NamaaRoutes.launch,
        NamaaRoutes.welcome,
        NamaaRoutes.accountFailed,
        NamaaRoutes.createAccount,
        NamaaRoutes.signIn,
      };
      final place = state.matchedLocation;
      return switch (account.state) {
        _ when isNew() => NamaaRoutes.welcome,
        _ when !launched => NamaaRoutes.launch,
        AccountOpening() => NamaaRoutes.launch,
        AccountFailed() => NamaaRoutes.accountFailed,
        // The start button is pressed: Welcome ends itself.
        SignedOut() when place == NamaaRoutes.welcome => null,
        SignedOut() when place == NamaaRoutes.createAccount => null,
        SignedOut() => NamaaRoutes.signIn,
        SignedIn() => outside.contains(place) ? NamaaRoutes.today : null,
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
        path: NamaaRoutes.welcome,
        builder: (context, state) => WelcomePage(
          onStart: (from) => router.go(NamaaRoutes.createAccount, extra: from),
        ),
      ),
      GoRoute(
        path: NamaaRoutes.createAccount,
        pageBuilder: (context, state) => switch (state.extra) {
          final Offset from => _spread(context, state, from),
          _ => _fade(context, state, const PlaceholderPage()),
        },
      ),
      GoRoute(
        path: NamaaRoutes.accountFailed,
        pageBuilder: (context, state) =>
            _fade(context, state, const AccountFailedPage()),
      ),
      GoRoute(
        path: NamaaRoutes.signIn,
        pageBuilder: (context, state) =>
            _fade(context, state, const PlaceholderPage()),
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
          GoRoute(
            path: NamaaRoutes.today,
            builder: (context, state) => const PlaceholderPage(),
          ),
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

/// What follows Welcome opens as a circle from its start button. Creating an
/// account has no design yet, so a placeholder stands there.
Page<void> _spread(BuildContext context, GoRouterState state, Offset from) =>
    CustomTransitionPage(
      key: state.pageKey,
      transitionDuration: NamaaMotion.of(context, NamaaMotion.calmEnter),
      transitionsBuilder: (context, animation, _, child) => NamaaSpread(
        from: from,
        shown: CurvedAnimation(
          parent: animation,
          curve: NamaaMotion.easeSpread,
        ),
        child: child,
      ),
      child: const PlaceholderPage(),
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
