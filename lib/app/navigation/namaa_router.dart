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
import 'package:namaa/app/widgets/namaa_plant.dart';
import 'package:namaa/app/widgets/namaa_spread.dart';
import 'package:namaa/core/sign_in/sign_in_page.dart';
import 'package:namaa/core/welcome/welcome_page.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/settings/device_settings_cubit.dart';

abstract final class NamaaRoutes {
  static const launch = '/launch';
  static const welcome = '/welcome';
  static const accountFailed = '/account-failed';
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
  // Where the app opens from, when a page of getting in ends.
  Offset? openedFrom;
  late final GoRouter router;
  return router = GoRouter(
    initialLocation: NamaaRoutes.launch,
    refreshListenable: _AccountChanges(account),
    redirect: (context, state) {
      const outside = {
        NamaaRoutes.launch,
        NamaaRoutes.welcome,
        NamaaRoutes.accountFailed,
        NamaaRoutes.signIn,
      };
      final place = state.matchedLocation;
      if (account.state is! SignedIn) openedFrom = null;
      return switch (account.state) {
        _ when isNew() => NamaaRoutes.welcome,
        _ when !launched => NamaaRoutes.launch,
        AccountOpening() => NamaaRoutes.launch,
        AccountFailed() => NamaaRoutes.accountFailed,
        // The start button is pressed: Welcome ends itself.
        SignedOut() when place == NamaaRoutes.welcome => null,
        // An account whose data is on its way waits there too.
        SignedOut() || GettingReady() when place == NamaaRoutes.signIn => null,
        SignedOut() || GettingReady() => NamaaRoutes.signIn,
        // The page ends itself: the drop of the code lands before the app
        // opens.
        SignedIn() when place == NamaaRoutes.signIn => null,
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
          onStart: (plant) => router.go(NamaaRoutes.signIn, extra: plant),
        ),
      ),
      GoRoute(
        path: NamaaRoutes.signIn,
        pageBuilder: (context, state) {
          // The plant of Welcome goes on in this page, from where it was. The
          // router forgets it when it looks again at who uses the app, so the
          // page is of one kind with it and without it: it would be made anew.
          final plant = state.extra as NamaaPlantOnItsWay?;
          return _fade(
            context,
            state,
            SignInPage(
              plant: plant,
              onIn: (from) {
                openedFrom = from;
                router.go(NamaaRoutes.today);
              },
            ),
            atOnce: plant != null,
          );
        },
      ),
      GoRoute(
        path: NamaaRoutes.accountFailed,
        pageBuilder: (context, state) =>
            _fade(context, state, const AccountFailedPage()),
      ),
      ShellRoute(
        pageBuilder: (context, state, child) {
          final places = AccountPlaces(
            account: () => (account.state as SignedIn).account,
            child: child,
          );
          final from = openedFrom;
          return from == null
              ? _fade(context, state, places)
              : _spread(context, state, places, from);
        },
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
Page<void> _fade(
  BuildContext context,
  GoRouterState state,
  Widget page, {
  bool atOnce = false,
}) => CustomTransitionPage(
  key: state.pageKey,
  transitionDuration: atOnce
      ? Duration.zero
      : NamaaMotion.of(context, IdentityMotion.launchFade),
  transitionsBuilder: (context, animation, _, child) =>
      FadeTransition(opacity: animation, child: child),
  child: page,
);

/// The app opens as a circle, over the page that let the person in.
Page<void> _spread(
  BuildContext context,
  GoRouterState state,
  Widget page,
  Offset from,
) => CustomTransitionPage(
  key: state.pageKey,
  transitionDuration: NamaaMotion.of(context, NamaaMotion.calmEnter),
  transitionsBuilder: (context, animation, _, child) => NamaaSpread(
    from: from,
    shown: CurveTween(curve: NamaaMotion.easeSpread).animate(animation),
    child: child,
  ),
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
