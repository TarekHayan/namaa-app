import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/core/sign_in/logic/sign_in_cubit.dart';
import 'package:namaa/core/sign_in/pieces/other_ways.dart';
import 'package:namaa/main.dart' as app;
import 'package:shared_preferences/shared_preferences.dart';

/// The real app, which opens on creating an account and presses Google itself.
/// From then on it says which screen shows.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final kept = await SharedPreferences.getInstance();
  await kept.setBool('device.welcomePassed', true);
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
  debugPrint('CHECK pressing');
  await hand.tap(mark.first);
  debugPrint('CHECK pressed');
}
