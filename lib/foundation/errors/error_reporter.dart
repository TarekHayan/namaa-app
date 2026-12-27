import 'package:flutter/foundation.dart';

/// Hears about every error that nobody expected, so none is silent, also when
/// the app could go on.
abstract interface class ErrorReporter {
  /// [details] is there when the interface failed to build, lay out or paint.
  void report(Object error, StackTrace stack, {FlutterErrorDetails? details});
}

/// Tells the log of the device.
///
/// An error can carry the user's own words, so a [release] build says only of
/// what kind it is and where. The service that receives errors from users is
/// chosen before the first release.
class ConsoleErrorReporter implements ErrorReporter {
  const ConsoleErrorReporter({this.release = kReleaseMode});

  final bool release;

  @override
  void report(Object error, StackTrace stack, {FlutterErrorDetails? details}) {
    if (release) {
      debugPrint('Error: ${error.runtimeType}\n$stack');
    } else if (details == null) {
      debugPrint('Error: $error\n$stack');
    } else {
      FlutterError.presentError(details);
    }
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
