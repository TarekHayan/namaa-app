import 'package:flutter/foundation.dart';
import 'package:namaa/foundation/errors/error_reporter.dart';

/// Remembers what was reported.
class HeardErrors implements ErrorReporter {
  final List<Object> errors = [];

  @override
  void report(Object error, StackTrace stack, {FlutterErrorDetails? details}) =>
      errors.add(error);
}
