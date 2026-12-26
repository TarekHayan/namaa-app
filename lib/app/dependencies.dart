import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';
import 'package:namaa/app/dependencies.config.dart';
import 'package:namaa/foundation/environment.dart';
import 'package:namaa/foundation/errors/error_reporter.dart';

/// Builds the parts of the app and hands each one what it needs. Only the start
/// of the app asks it: a screen reads what its parents provide.
final GetIt dependencies = GetIt.asNewInstance();

@InjectableInit(
  preferRelativeImports: false,
  ignoreUnregisteredTypes: [NamaaEnvironment, ErrorReporter],
)
Future<void> prepareDependencies(
  NamaaEnvironment environment,
  ErrorReporter reporter,
) async {
  dependencies
    ..registerSingleton(environment)
    ..registerSingleton(reporter);
  await dependencies.init();
}
