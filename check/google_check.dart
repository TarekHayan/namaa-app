import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/core/sign_in/logic/sign_in_cubit.dart';
import 'package:namaa/core/sign_in/pieces/other_ways.dart';
import 'package:namaa/main.dart' as app;
import 'package:shared_preferences/shared_preferences.dart';

/// The real app, which opens on creating an account and presses Google itself.
/// From then on it says which screen shows.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SharedPreferencesAsync().setBool('device.welcomePassed', true);
  await app.main();
  // Nothing can be looked for before the first frame.
  await WidgetsBinding.instance.endOfFrame;
  final hand = LiveWidgetController(WidgetsBinding.instance);
  final mark = find.byType(GoogleMark);
  for (var i = 0; i < 60 && mark.evaluate().isEmpty; i++) {
    await Future<void>.delayed(const Duration(seconds: 1));
  }
  await Future<void>.delayed(const Duration(seconds: 8));
  final cubit = mark.evaluate().first.read<SignInCubit>();
  cubit.emailChanged('nour@example.com');
  void say() => debugPrint(
    'CHECK screen=${cubit.state.screen.name} news=${cubit.state.news?.name} '
    'window=${cubit.state.withGoogle} email=${cubit.state.email}',
  );
  say();
  cubit.stream.listen((_) => say());
  // As after Welcome, which follows the connection and then stops.
  Future<void> stop() async {
    final net = Connectivity().onConnectivityChanged.listen((_) {});
    await Future<void>.delayed(const Duration(seconds: 1));
    await net.cancel();
  }

  if (Platform.isIOS || Platform.isMacOS) {
    await stop();
    debugPrint(
      'CHECK package says ${await Connectivity().checkConnectivity()}',
    );
    await stop();
  }
  debugPrint('CHECK pressing');
  await hand.tap(mark.first);
  debugPrint('CHECK pressed');
  if (defaultTargetPlatform != TargetPlatform.android) return;
  // What Google says, in its own words, once the app has had its answer.
  await Future<void>.delayed(const Duration(seconds: 30));
  try {
    await GoogleSignIn.instance.authenticate();
  } on Object catch (e) {
    debugPrint('CHECK google: $e');
  }
}
