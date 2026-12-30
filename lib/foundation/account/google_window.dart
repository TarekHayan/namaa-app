import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:namaa/foundation/account/sign_in_problem.dart';

/// What Google's window gave: its token for the person, and the nonce whose
/// hash is in the token.
typedef GoogleToken = ({String idToken, String nonce});

/// Opens the window of Google. Null when the person closed it.
typedef AskGoogle = Future<GoogleToken?> Function();

/// Google's own window over the app. One per run of the app, since their
/// package may be set up only once.
class GoogleWindow {
  /// Whom an Android phone asks a token for. An iPhone has its own in
  /// `Info.plist`.
  static const _server =
      '722570624861-vvfi7k5am5u5b38esvhpabr8hmereq3h'
      '.apps.googleusercontent.com';

  /// The nonce that their package was set up with.
  Future<String>? _nonce;

  Future<GoogleToken?> ask() async {
    try {
      final nonce = await (_nonce ??= _setUp());
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) throw StateError('Google gave no token');
      // So that the next time asks which account.
      try {
        await GoogleSignIn.instance.signOut();
      } on Object {
        // It costs nothing.
      }
      return (idToken: idToken, nonce: nonce);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      rethrow;
    } on PlatformException catch (e) {
      // An iPhone passes on an error that is not of Google's own kind with the
      // name of its domain and its number.
      if (e.code.startsWith('NSURLErrorDomain') ||
          e.code == 'org.openid.appauth.general: -5') {
        throw SignInProblem.offline;
      }
      rethrow;
    }
  }

  Future<String> _setUp() async {
    final random = Random.secure();
    final nonce = base64UrlEncode(
      List.generate(32, (_) => random.nextInt(256)),
    );
    try {
      await GoogleSignIn.instance.initialize(
        serverClientId: defaultTargetPlatform == TargetPlatform.android
            ? _server
            : null,
        nonce: '${sha256.convert(utf8.encode(nonce))}',
      );
    } on Object {
      // The next press tries again.
      _nonce = null;
      rethrow;
    }
    return nonce;
  }
}
