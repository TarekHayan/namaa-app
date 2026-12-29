import 'package:injectable/injectable.dart';

/// What a code is for.
enum CodeKind { confirm, recover }

/// Remembers when a code was sent, so that a screen can show the wait for the
/// next one and say that a code is old. In memory only: the server keeps the
/// real limits.
@lazySingleton
class SentCodes {
  SentCodes({@ignoreParam this.now = DateTime.now});

  /// Between two codes.
  static const wait = Duration(seconds: 60);

  /// For how long a code is good.
  static const lasts = Duration(hours: 1);

  final DateTime Function() now;
  final Map<(CodeKind, String), DateTime> _sent = {};

  /// One email, however it was typed.
  static String same(String email) => email.trim().toLowerCase();

  /// With [left] of the wait to go, the code was sent some time before now.
  void sent(CodeKind kind, String email, {Duration left = wait}) =>
      _sent[(kind, same(email))] = now().subtract(wait - left);

  /// A code works once, so there is nothing on its way any more.
  void used(CodeKind kind, String email) => _sent.remove((kind, same(email)));

  /// Zero when another code may be sent.
  Duration untilNext(CodeKind kind, String email) {
    final at = _sent[(kind, same(email))];
    if (at == null) return Duration.zero;
    final left = wait - now().difference(at);
    return left.isNegative ? Duration.zero : left;
  }

  /// True only when we know that the code was sent too long ago.
  bool isOld(CodeKind kind, String email) {
    final at = _sent[(kind, same(email))];
    return at != null && now().difference(at) > lasts;
  }
}
