import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// What the device feels, as a test says it.
class TestSenses {
  TestSenses(WidgetTester tester) {
    final messenger = tester.binding.defaultBinaryMessenger;
    void answers(String name, Object? Function(MethodCall call) answer) {
      final channel = MethodChannel(name);
      messenger.setMockMethodCallHandler(channel, (call) async => answer(call));
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    }

    void tells(String name, void Function(MockStreamHandlerEventSink?) keep) {
      final channel = EventChannel(name);
      messenger.setMockStreamHandler(
        channel,
        MockStreamHandler.inline(
          onListen: (_, sink) {
            keep(sink);
          },
          onCancel: (_) {
            keep(null);
          },
        ),
      );
      addTearDown(() => messenger.setMockStreamHandler(channel, null));
    }

    const plus = 'dev.fluttercommunity.plus';
    answers('$plus/sensors/method', (_) => null);
    answers('$plus/connectivity', (_) => ['none']);
    answers('namaa/shake_to_undo', (call) {
      undoByShaking = call.arguments as bool;
      return null;
    });
    tells('$plus/sensors/user_accel', (sink) => _moves = sink);
    tells('$plus/sensors/accelerometer', (sink) => _held = sink);
    tells('$plus/connectivity_status', (sink) => _net = sink);
  }

  MockStreamHandlerEventSink? _moves;
  MockStreamHandlerEventSink? _held;
  MockStreamHandlerEventSink? _net;

  bool undoByShaking = true;
  bool get feelsMovement => _moves != null;

  /// How gravity pulls on the phone.
  void hold(double x, double y, double z) => _held!.success([x, y, z, 0.0]);
  void move(double strength) => _moves!.success([strength, 0.0, 0.0, 0.0]);
  void connect(bool online) => _net!.success([online ? 'wifi' : 'none']);
}
