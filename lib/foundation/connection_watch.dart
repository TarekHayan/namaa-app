import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Follows the connection of the device. Only a change of it is told.
class ConnectionWatch {
  ConnectionWatch(this.onOnline);

  final void Function(bool online) onOnline;

  StreamSubscription<Object?>? _net;
  bool? _online;
  bool _closed = false;

  /// Whether the device has a connection now. True when it cannot tell, so that
  /// the try itself says.
  static Future<bool> isOnline() async {
    try {
      return await _isOnline();
    } on Exception {
      return true;
    }
  }

  Future<void> follow() async {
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

  /// Once nobody follows the connection, the package on an Apple device stops
  /// looking, and its next answer is "none" before it has looked again. So a
  /// "none" there is believed only when it stays. Who follows is told by itself.
  static Future<bool> _isOnline() async {
    final net = Connectivity();
    var online = _connected(await net.checkConnectivity());
    final apple =
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
    for (var i = 0; apple && !online && i < 4; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      online = _connected(await net.checkConnectivity());
    }
    return online;
  }

  static bool _connected(List<ConnectivityResult> now) =>
      now.any((result) => result != ConnectivityResult.none);

  void close() {
    _closed = true;
    unawaited(_net?.cancel());
  }
}
