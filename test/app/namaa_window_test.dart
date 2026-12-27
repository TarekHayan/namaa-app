import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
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

  test('every desktop opens at the same size, and not below the smallest', () {
    const opens = {
      'windows/runner/main.cpp': r'Win32Window::Size size\((\d+), (\d+)\);',
      'linux/runner/my_application.cc':
          r'gtk_window_set_default_size\(window, (\d+), (\d+)\);',
      'macos/Runner/MainFlutterWindow.swift':
          r'let opening = NSSize\(width: (\d+), height: (\d+)\)',
    };
    final sizes = {
      for (final MapEntry(key: path, value: line) in opens.entries)
        if (RegExp(line).firstMatch(File(path).readAsStringSync())
            case final size?)
          path: Size(double.parse(size[1]!), double.parse(size[2]!)),
    };
    expect(sizes.keys, opens.keys);
    expect(sizes.values.toSet(), hasLength(1));
    final Size(:width, :height) = sizes.values.first;
    expect(width, greaterThanOrEqualTo(NamaaDesktop.windowMinWidth));
    expect(height, greaterThanOrEqualTo(NamaaDesktop.windowMinHeight));
  });
}
