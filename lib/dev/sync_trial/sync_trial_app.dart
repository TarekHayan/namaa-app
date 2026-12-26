import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/dependencies.dart';
import 'package:namaa/app/namaa_app.dart';
import 'package:namaa/app/navigation/namaa_router.dart';
import 'package:namaa/app/widgets/namaa_window.dart';
import 'package:namaa/dev/sync_trial/sync_trial_data.dart';
import 'package:namaa/dev/sync_trial/sync_trial_home.dart';
import 'package:namaa/dev/sync_trial/sync_trial_sign_in.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/environment.dart';
import 'package:namaa/foundation/errors/error_reporter.dart';

/// The real app with two simple pages, to try signing in, saving on the device
/// and the synchronization by hand:
/// `flutter run -t lib/dev/sync_trial/sync_trial_app.dart
/// --dart-define-from-file=.secrets/staging.json`.
///
/// Its pages are not designs, and they go when the owner has approved what is
/// under them. The app itself never imports them.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final problems = TrialProblems();
  reportUncaughtErrors(problems);
  await NamaaWindow.start();
  await prepareDependencies(NamaaEnvironment.fromBuild(), problems);
  final account = AccountCubit(
    settings: dependencies(),
    session: dependencies(),
    files: trialFiles(dependencies(), problems),
    build: TrialDatabase.new,
    reporter: problems,
  );
  unawaited(account.open());
  runApp(
    NamaaApp(
      router: namaaRouter(
        account,
        signIn: const TrialSignIn(),
        home: TrialHome(problems: problems),
      ),
      settings: dependencies(),
      account: account,
    ),
  );
}

/// Shows the last problem on the page, because a phone has no console.
class TrialProblems extends ValueNotifier<String?> implements ErrorReporter {
  TrialProblems() : super(null);

  final _console = const ConsoleErrorReporter();

  @override
  void report(Object error, StackTrace stack, {FlutterErrorDetails? details}) {
    _console.report(error, stack, details: details);
    // An error can come while the page is being built.
    scheduleMicrotask(() => value = '$error');
  }
}
