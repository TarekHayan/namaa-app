import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/app/widgets/namaa_window.dart';

void main() {
  /// What the app asks of the window when it starts on [platform].
  Future<List<String>> asked(
    WidgetTester tester,
    TargetPlatform platform,
  ) async {
    const channel = MethodChannel('window_manager');
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      calls.add(call.method);
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    addTearDown(() => NamaaWindow.framed = false);
    debugDefaultTargetPlatformOverride = platform;
    await NamaaWindow.start();
    debugDefaultTargetPlatformOverride = null;
    return calls;
  }

  testWidgets('a Mac window is never made see-through', (tester) async {
    final calls = await asked(tester, TargetPlatform.macOS);
    expect(calls, contains('setMinimumSize'));
    expect(calls, isNot(contains('setTitleBarStyle')));
    expect(NamaaWindow.framed, isTrue);
  });

  testWidgets('Windows loses the bar of the system', (tester) async {
    final calls = await asked(tester, TargetPlatform.windows);
    expect(calls, contains('setTitleBarStyle'));
  });
}
