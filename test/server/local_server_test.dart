import 'package:flutter_test/flutter_test.dart';

import '../support/test_server.dart';
import 'server_rules.dart';

void main() {
  late LocalServer server;

  setUpAll(() async => server = await LocalServer.start());
  tearDownAll(() => server.stop());

  serverRules(() => server);
}
