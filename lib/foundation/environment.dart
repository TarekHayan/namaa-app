import 'package:flutter/foundation.dart';

/// Which server this build talks to. It is chosen when the app is built, with
/// `--dart-define-from-file=.secrets/staging.json`.
@immutable
class NamaaEnvironment {
  const NamaaEnvironment({
    required this.name,
    required this.serverUrl,
    required this.serverKey,
  });

  /// Throws [MissingSetting] when the build has no settings.
  factory NamaaEnvironment.fromBuild() => NamaaEnvironment.read(const {
    nameSetting: String.fromEnvironment(nameSetting),
    urlSetting: String.fromEnvironment(urlSetting),
    keySetting: String.fromEnvironment(keySetting),
  });

  factory NamaaEnvironment.read(Map<String, String> settings) {
    String need(String setting) {
      final value = settings[setting] ?? '';
      return value.isEmpty ? throw MissingSetting(setting) : value;
    }

    return NamaaEnvironment(
      name: need(nameSetting),
      serverUrl: need(urlSetting),
      serverKey: need(keySetting),
    );
  }

  static const nameSetting = 'NAMAA_ENVIRONMENT';
  static const urlSetting = 'NAMAA_SERVER_URL';
  static const keySetting = 'NAMAA_SERVER_KEY';

  /// `staging` or `production`.
  final String name;
  final String serverUrl;

  /// The publishable key: it is made to be inside the app.
  final String serverKey;
}

class MissingSetting implements Exception {
  const MissingSetting(this.setting);

  final String setting;

  @override
  String toString() =>
      'This build has no $setting. '
      'Build it with --dart-define-from-file=<settings file>.';
}
