import 'dart:async';
import 'dart:math' as math;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// Finds shakes in how strongly the phone moves.
class WelcomeShakes {
  static const double _peak = 11;
  static const _between = Duration(milliseconds: 150);
  static const _within = Duration(milliseconds: 900);
  static const _rest = Duration(milliseconds: 1100);

  final _peaks = <Duration>[];
  Duration? _last;
  Duration? _restsUntil;

  /// Takes the strength of a movement in m/s², without gravity. Three peaks
  /// close to each other are a shake.
  ({bool peak, bool shake}) feel(double strength, Duration now) {
    final last = _last;
    if (strength <= _peak || last != null && now - last < _between) {
      return (peak: false, shake: false);
    }
    _last = now;
    _peaks
      ..add(now)
      ..removeWhere((peak) => now - peak > _within);
    final rests = _restsUntil;
    if (_peaks.length < 3 || rests != null && now < rests) {
      return (peak: true, shake: false);
    }
    _peaks.clear();
    _restsUntil = now + _rest;
    return (peak: true, shake: true);
  }
}

/// How the phone is held, from -1 to 1 on each side, from where gravity pulls.
/// A phone that is held in the hand to read is at rest.
Offset welcomeTilt(double x, double y, double z) {
  final side = math.atan2(-x, math.sqrt(y * y + z * z)) * 180 / math.pi;
  final front = math.atan2(y, z) * 180 / math.pi;
  return Offset(
    (side / 32).clamp(-1.0, 1.0),
    ((front - 45) / 40).clamp(-1.0, 1.0),
  );
}

/// What the device feels while Welcome shows: shakes, how it is held, and its
/// connection.
class WelcomeSenses {
  WelcomeSenses({
    required this.onPeak,
    required this.onShake,
    required this.onTilt,
    required this.onOnline,
  });

  final VoidCallback onPeak;
  final VoidCallback onShake;
  final ValueChanged<Offset> onTilt;
  final ValueChanged<bool> onOnline;

  static const _undoChannel = MethodChannel('namaa/shake_to_undo');

  final _shakes = WelcomeShakes();
  final _time = Stopwatch()..start();
  final _moves = <StreamSubscription<Object?>>[];
  StreamSubscription<Object?>? _net;
  bool? _online;
  bool _closed = false;

  /// Follows the connection of the device. Only a change of it is told.
  Future<void> followConnection() async {
    final net = Connectivity();
    try {
      _online = _connected(await net.checkConnectivity());
    } on Exception {
      return;
    }
    if (_closed) return;
    _net = net.onConnectivityChanged.listen((now) {
      final online = _connected(now);
      if (online == _online) return;
      _online = online;
      onOnline(online);
    }, onError: (_) {});
  }

  static bool _connected(List<ConnectivityResult> now) =>
      now.any((result) => result != ConnectivityResult.none);

  /// Feels the movement of the phone, or stops. A phone without the sensor
  /// feels nothing.
  void feelMovement(bool on) {
    if (on == _moves.isNotEmpty) return;
    _undoByShaking(!on);
    if (!on) {
      _stopFeeling();
      return onTilt(Offset.zero);
    }
    _moves
      ..add(
        userAccelerometerEventStream(
          samplingPeriod: SensorInterval.gameInterval,
        ).listen((move) {
          final strength = math.sqrt(
            move.x * move.x + move.y * move.y + move.z * move.z,
          );
          final felt = _shakes.feel(strength, _time.elapsed);
          if (felt.peak) onPeak();
          if (felt.shake) onShake();
        }, onError: (_) {}),
      )
      ..add(
        accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval)
            .listen(
              (pull) => onTilt(welcomeTilt(pull.x, pull.y, pull.z)),
              onError: (_) {},
            ),
      );
  }

  /// An iPhone offers to undo when it is shaken.
  void _undoByShaking(bool on) {
    if (defaultTargetPlatform != TargetPlatform.iOS) return;
    unawaited(
      _undoChannel.invokeMethod<void>('set', on).catchError((Object _) {}),
    );
  }

  void _stopFeeling() {
    for (final move in _moves) {
      unawaited(move.cancel());
    }
    _moves.clear();
  }

  void close() {
    _closed = true;
    if (_moves.isNotEmpty) _undoByShaking(true);
    _stopFeeling();
    unawaited(_net?.cancel());
  }
}
