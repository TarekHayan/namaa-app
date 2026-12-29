import 'dart:convert';

import 'package:flutter/services.dart';

/// Loads the fonts of the app. Without them every letter in a test is a wide
/// square, so nothing can be said about what fits.
Future<void> loadRealFonts() async {
  final manifest =
      json.decode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(family['family'] as String);
    for (final font in (family['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}
