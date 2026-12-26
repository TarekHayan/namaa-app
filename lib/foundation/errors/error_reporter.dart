import 'package:flutter/foundation.dart';

/// Hears about every error that nobody handled, so none is silent.
abstract interface class ErrorReporter {
  /// [details] is there when the interface failed to build, lay out or paint.
  void report(Object error, StackTrace stack, {FlutterErrorDetails? details});
}

/// Tells the developer at the console.
///
/// A release build says nothing: an error can carry the user's own words. The
/// service that receives errors from users is chosen before the first release.
class ConsoleErrorReporter implements ErrorReporter {
  const ConsoleErrorReporter();

  @override
  void report(Object error, StackTrace stack, {FlutterErrorDetails? details}) {
    if (kReleaseMode) return;
    details == null
        ? debugPrint('Uncaught: $error\n$stack')
        : FlutterError.presentError(details);
  }
}

/// Sends what the interface and the background fail with to [reporter].
void reportUncaughtErrors(ErrorReporter reporter) {
  FlutterError.onError = (details) => reporter.report(
    details.exception,
    details.stack ?? StackTrace.empty,
    details: details,
  );
  PlatformDispatcher.instance.onError = (error, stack) {
    reporter.report(error, stack);
    return true;
  };
}
