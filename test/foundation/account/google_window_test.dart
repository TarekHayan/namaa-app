import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:namaa/foundation/account/google_window.dart';
import 'package:namaa/foundation/account/sign_in_problem.dart';

/// Stands in for the phone's side of Google's package.
class _Google extends GoogleSignInPlatform {
  final nonces = <String?>[], servers = <String?>[];
  int asked = 0, signedOut = 0;

  /// What the next of each does instead.
  Object? initFails, authenticateFails, signOutFails;
  String? idToken = 'token';

  @override
  Future<void> init(InitParameters params) async {
    nonces.add(params.nonce);
    servers.add(params.serverClientId);
    if (initFails case final error?) {
      initFails = null;
      throw error;
    }
  }

  @override
  Future<AuthenticationResults> authenticate(
    AuthenticateParameters params,
  ) async {
    asked++;
    if (authenticateFails case final error?) throw error;
    return AuthenticationResults(
      user: const GoogleSignInUserData(email: 'nour@gmail.com', id: '1'),
      authenticationTokens: AuthenticationTokenData(idToken: idToken),
    );
  }

  @override
  Future<void> signOut(SignOutParams params) async {
    signedOut++;
    if (signOutFails case final error?) throw error;
  }

  @override
  Stream<AuthenticationEvent>? get authenticationEvents => null;

  /// The rest of the package is not asked.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Google google;
  late GoogleWindow window;

  setUp(() {
    GoogleSignInPlatform.instance = google = _Google();
    window = GoogleWindow();
  });

  test('Google gets the hash of the nonce, and the server the nonce', () async {
    final token = (await window.ask())!;
    expect(token.idToken, 'token');
    expect(base64Url.decode(token.nonce).length, greaterThanOrEqualTo(32));
    expect(google.nonces, ['${sha256.convert(utf8.encode(token.nonce))}']);
  });

  test('only Android names the server that the token is for', () async {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await window.ask();
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await GoogleWindow().ask();
    expect(google.servers, [endsWith('.apps.googleusercontent.com'), isNull]);
  });

  test('the package is set up once', () async {
    final first = await window.ask();
    final second = await window.ask();
    expect(google.nonces, hasLength(1));
    expect(second!.nonce, first!.nonce);
    expect(google.asked, 2);
  });

  test('a set-up that failed is tried again', () async {
    google.initFails = StateError('no');
    await expectLater(window.ask(), throwsStateError);
    expect(google.asked, 0);
    final token = (await window.ask())!;
    expect(google.nonces, hasLength(2));
    expect(google.nonces.last, '${sha256.convert(utf8.encode(token.nonce))}');
  });

  for (final code in [
    GoogleSignInExceptionCode.canceled,
    GoogleSignInExceptionCode.interrupted,
  ]) {
    test('${code.name} reads as closed', () async {
      google.authenticateFails = GoogleSignInException(code: code);
      expect(await window.ask(), isNull);
      expect(google.signedOut, 0);
    });
  }

  test('any other error is passed on', () async {
    google.authenticateFails = const GoogleSignInException(
      code: GoogleSignInExceptionCode.unknownError,
    );
    await expectLater(window.ask(), throwsA(isA<GoogleSignInException>()));
  });

  test('no token is an error', () async {
    google.idToken = null;
    await expectLater(window.ask(), throwsStateError);
  });

  test('a lost connection reads as offline', () async {
    for (final code in [
      'NSURLErrorDomain: -1009',
      'org.openid.appauth.general: -5',
    ]) {
      google.authenticateFails = PlatformException(code: code);
      await expectLater(window.ask(), throwsA(SignInProblem.offline));
    }
  });

  test('the package is signed out after the token is in hand', () async {
    await window.ask();
    expect(google.signedOut, 1);
  });

  test('a sign-out that fails costs nothing', () async {
    google.signOutFails = StateError('no');
    expect((await window.ask())!.idToken, 'token');
  });
}
