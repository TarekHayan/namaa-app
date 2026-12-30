import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/foundation/connection_watch.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dev.fluttercommunity.plus/connectivity');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  /// The package gives these one after the other, and then the last one again.
  late List<String> answers;
  late int asked;

  setUp(() {
    asked = 0;
    messenger.setMockMethodCallHandler(channel, (_) async {
      final at = asked++;
      return [answers[at < answers.length ? at : answers.length - 1]];
    });
  });
  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  for (final apple in [TargetPlatform.iOS, TargetPlatform.macOS]) {
    test('${apple.name}: a first "none" is not believed', () async {
      debugDefaultTargetPlatformOverride = apple;
      answers = ['none', 'wifi'];
      expect(await ConnectionWatch.isOnline(), isTrue);
    });

    test('${apple.name}: a "none" that stays is', () async {
      debugDefaultTargetPlatformOverride = apple;
      answers = ['none'];
      expect(await ConnectionWatch.isOnline(), isFalse);
    });
  }

  test('any other device is asked once', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    answers = ['none', 'wifi'];
    expect(await ConnectionWatch.isOnline(), isFalse);
    expect(asked, 1);
  });
}
