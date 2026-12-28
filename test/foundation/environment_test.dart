import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/foundation/environment.dart';

void main() {
  const settings = {
    NamaaEnvironment.urlSetting: 'https://example.test',
    NamaaEnvironment.keySetting: 'a-key',
  };

  test('the settings of the build choose the server', () {
    final environment = NamaaEnvironment.read(settings);
    expect(environment.serverUrl, 'https://example.test');
    expect(environment.serverKey, 'a-key');
  });

  for (final setting in settings.keys) {
    test('a build without $setting stops and names it', () {
      expect(
        () => NamaaEnvironment.read({...settings, setting: ''}),
        throwsA(
          isA<MissingSetting>().having(
            (e) => '$e',
            'message',
            contains(setting),
          ),
        ),
      );
    });
  }

  test('this test run was built without settings', () {
    expect(NamaaEnvironment.fromBuild, throwsA(isA<MissingSetting>()));
  });
}
