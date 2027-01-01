import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// On an Intel graphics card Impeller stutters in a large window, so Windows,
/// Linux and Intel Macs draw with Skia:
/// docs/adr/0004-desktops-draw-with-skia.md.
/// No test sees the engine of a real window, so these guard the settings.
void main() {
  /// The code of [path] without its comments.
  String code(String path) =>
      File(path)
          .readAsLinesSync()
          .where((line) => !line.trimLeft().startsWith('//'))
          .join('\n');

  test('Windows draws with Skia', () {
    expect(
      code('windows/runner/main.cpp'),
      contains(
        'project.set_impeller_switch(flutter::ImpellerSwitch::Disabled);',
      ),
    );
  });

  test('Linux draws with Skia', () {
    expect(
      code('linux/runner/my_application.cc'),
      contains('fl_dart_project_set_enable_impeller(project, FALSE);'),
    );
  });

  test('a Mac with an Intel chip draws with Skia, and only that one', () {
    final window = code('macos/Runner/MainFlutterWindow.swift');
    expect(
      window,
      matches(
        RegExp(
          r'#if arch\(x86_64\)\s+private class IntelProject: FlutterDartProject \{'
          r'\s+@objc var enableImpeller: Bool \{ false \}',
        ),
      ),
    );
    expect(
      window,
      matches(
        RegExp(
          r'#if arch\(x86_64\)\s+let flutterViewController = '
          r'FlutterViewController\(project: IntelProject\(\)\)\s+#else\s+'
          r'let flutterViewController = FlutterViewController\(\)\s+#endif',
        ),
      ),
    );
  });

  test('that Mac still finds where the letters of a word part', () {
    expect(
      code('macos/Runner/MainFlutterWindow.swift'),
      matches(
        RegExp(
          r'@objc var ICUDataPath: String\? \{\s+'
          r'Bundle\(for: FlutterDartProject\.self\)'
          r'\.path\(forResource: "icudtl\.dat", ofType: nil\)',
        ),
      ),
    );
  });

  test('nothing in the app needs an effect that Skia does not have', () {
    final users = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          if (code(file.path).contains('ImageFilter.shader(')) file.path,
    ];
    expect(users, isEmpty);
  });
}
