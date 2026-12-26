import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/dependencies.dart';
import 'package:namaa/app/namaa_app.dart';
import 'package:namaa/app/widgets/namaa_window.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/environment.dart';
import 'package:namaa/foundation/errors/error_reporter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const reporter = ConsoleErrorReporter();
  reportUncaughtErrors(reporter);
  await NamaaWindow.start();
  final NamaaEnvironment environment;
  try {
    environment = NamaaEnvironment.fromBuild();
  } on MissingSetting catch (e) {
    runApp(UnfinishedBuild(e));
    return;
  }
  await prepareDependencies(environment, reporter);
  final account = dependencies<AccountCubit>();
  // The launch plays meanwhile.
  unawaited(account.open());
  runApp(
    NamaaApp(
      router: dependencies(),
      settings: dependencies(),
      account: account,
    ),
  );
}

/// Tells a developer what their build lacks. No user gets such a build.
class UnfinishedBuild extends StatelessWidget {
  const UnfinishedBuild(this.problem, {super.key});

  final MissingSetting problem;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Center(child: Text('$problem', textAlign: TextAlign.center)),
  );
}
