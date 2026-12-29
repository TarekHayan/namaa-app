import 'dart:async';
import 'dart:io';

import 'package:http/http.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Why the server did not do what was asked, for a screen to say it.
enum Failure {
  /// The server cannot be reached. Trying again later helps.
  offline,

  /// The server does not know this device any more.
  signInAgain,

  /// The server says that the session of this device has ended.
  sessionEnded,

  notAllowed,

  /// A mistake of ours. It is reported.
  unexpected;

  factory Failure.of(Object error) => switch (error) {
    TimeoutException() ||
    IOException() ||
    ClientException() ||
    AuthRetryableFetchException() ||
    // Somebody on the way answered in the place of the server.
    AuthUnknownException() => offline,
    PostgrestException(code: 'PT401', message: 'session_ended') => sessionEnded,
    PostgrestException(code: 'PGRST301' || 'PGRST302' || 'PGRST303') =>
      signInAgain,
    PostgrestException(code: '42501') => notAllowed,
    // The server does not reach its database, or somebody on the way answered
    // in its place.
    PostgrestException(code: final code?)
        when RegExp(r'^(PGRST00\d|429|5\d\d)$').hasMatch(code) =>
      offline,
    AuthApiException(code: 'invalid_credentials') => notAllowed,
    AuthApiException(statusCode: '429') => offline,
    AuthException() => signInAgain,
    _ => unexpected,
  };
}
