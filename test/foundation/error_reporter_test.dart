import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/foundation/errors/error_reporter.dart';

import '../support/heard_errors.dart';

void main() {
  late HeardErrors heard;

  setUp(() {
    final interface = FlutterError.onError;
    final background = PlatformDispatcher.instance.onError;
    addTearDown(() {
      FlutterError.onError = interface;
      PlatformDispatcher.instance.onError = background;
    });
    reportUncaughtErrors(heard = HeardErrors());
  });

  test('a release build tells the log the kind, and never the words', () {
    final log = <String?>[];
    final print = debugPrint;
    addTearDown(() => debugPrint = print);
    debugPrint = (line, {wrapWidth}) => log.add(line);
    const error = FormatException('a-very-private-thought');
    const ConsoleErrorReporter(release: true).report(
      error,
      StackTrace.fromString('there'),
      details: const FlutterErrorDetails(exception: error),
    );
    expect(log.single, 'Error: FormatException\nthere');
    const ConsoleErrorReporter(release: false)
        .report(error, StackTrace.fromString('there'));
    expect(log.last, contains('a-very-private-thought'));
  });

  test('an error of the interface is heard once', () {
    FlutterError.reportError(const FlutterErrorDetails(exception: 'paint'));
    expect(heard.errors, ['paint']);
  });

  test(
    'an error of the background is heard once and does not stop the app',
    () {
      final handled = PlatformDispatcher.instance.onError!(
        'network',
        StackTrace.current,
      );
      expect(handled, isTrue);
      expect(heard.errors, ['network']);
    },
  );
}
