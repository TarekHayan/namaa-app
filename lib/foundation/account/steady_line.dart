import 'dart:convert';

import 'package:http/http.dart';

/// The connection to the server. It keeps the session through two things that
/// would otherwise cost it:
///
/// - The auth client ends the session on every refusal, even when the server
///   is only busy, or when something on the way answered in its place. So only
///   a refusal of [_ends] reaches it as one.
/// - On a device whose clock is ahead every new session looks old, and the auth
///   client would ask for another one every few seconds.
class SteadyLine extends BaseClient {
  SteadyLine([Client? line, this._limit = const Duration(seconds: 30)])
    : _line = line ?? Client();

  final Client _line;

  /// A screen waits for the auth server, so not longer than this. A renewal has
  /// no limit: a renewed session that comes late must not be lost.
  final Duration _limit;

  /// By these the auth server says that the session is over.
  static const _ends = {
    'refresh_token_not_found',
    'refresh_token_already_used',
    'session_not_found',
    'session_expired',
    'user_not_found',
    'user_banned',
  };
  ({Response answer, Map<String, dynamic> session, DateTime at})? _newest;

  /// The server does not take the newest session, so the next refresh asks.
  void doubt() => _newest = null;

  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    final refreshing =
        request is Request &&
        request.url.path.endsWith('/auth/v1/token') &&
        request.url.queryParameters['grant_type'] == 'refresh_token';
    if (!refreshing) {
      if (!request.url.path.contains('/auth/v1/')) return _line.send(request);
      // The limit is for the whole answer, not for its head only.
      final answer = await _line
          .send(request)
          .then(Response.fromStream)
          .timeout(_limit);
      return _pass(answer, answer.statusCode, request);
    }

    final asked = _read(request.body)?['refresh_token'];
    if (_newest case (:final answer, :final session, :final at)
        when session['refresh_token'] == asked &&
            DateTime.now().difference(at) < _use(session)) {
      return _pass(answer, answer.statusCode, request);
    }
    final answer = await Response.fromStream(await _line.send(request));
    final said = _read(answer.body);
    final renewed =
        answer.statusCode == 200 &&
        said?['access_token'] is String &&
        said?['refresh_token'] is String;
    if (renewed) {
      _newest = (answer: answer, session: said!, at: DateTime.now());
    }
    // Only the server's own word means that the session has ended.
    final ended =
        answer.statusCode >= 400 &&
        answer.statusCode < 500 &&
        // The older form of the answer names it in the second.
        (_ends.contains(said?['code']) || _ends.contains(said?['error_code']));
    return _pass(answer, renewed || ended ? answer.statusCode : 503, request);
  }

  /// For how long a new session is good without asking.
  static Duration _use(Map<String, dynamic> session) =>
      Duration(seconds: session['expires_in'] as int? ?? 0) * 0.8;

  static Map<String, dynamic>? _read(String body) {
    try {
      return jsonDecode(body) as Map<String, dynamic>;
    } on Object {
      return null;
    }
  }

  static StreamedResponse _pass(
    Response answer,
    int status,
    BaseRequest request,
  ) => StreamedResponse(
    Stream.value(answer.bodyBytes),
    status,
    headers: answer.headers,
    request: request,
  );

  @override
  void close() => _line.close();
}
