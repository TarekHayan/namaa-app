import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// What the app needs from the project of each system. No test runs with these
/// settings, and without them the app fails only on a user's device, so these
/// guard the files.
void main() {
  /// The settings of [path] without its comments.
  String settings(String path) =>
      File(path)
          .readAsStringSync()
          .replaceAll(RegExp('<!--.*?-->', dotAll: true), '')
          .replaceAll(RegExp(r'^\s*#.*$', multiLine: true), '');

  test('Android reaches the internet and backs up no encrypted file', () {
    final manifest = settings('android/app/src/main/AndroidManifest.xml');
    expect(
      manifest,
      contains(
        '<uses-permission android:name="android.permission.INTERNET" />',
      ),
    );
    expect(manifest, contains('android:allowBackup="false"'));
  });

  for (final build in ['DebugProfile', 'Release']) {
    test('a Mac lets the $build build reach the internet', () {
      expect(
        settings('macos/Runner/$build.entitlements'),
        matches(
          RegExp(r'<key>com\.apple\.security\.network\.client</key>\s*<true/>'),
        ),
      );
    });
  }

  test('Linux catches errors with the library of the system', () {
    expect(
      settings('linux/runner/CMakeLists.txt'),
      matches(
        RegExp(
          r'target_link_options\(\$\{BINARY_NAME\} BEFORE PRIVATE\s+'
          r'"LINKER:--push-state,--no-as-needed,-lgcc_s,--pop-state"\)',
        ),
      ),
    );
  });
}
