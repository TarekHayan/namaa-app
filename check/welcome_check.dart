import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart' hide expect;
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/dependencies.dart';
import 'package:namaa/app/navigation/placeholder_page.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_window.dart';
import 'package:namaa/core/sign_in/sign_in_page.dart';
import 'package:namaa/core/welcome/logic/welcome_cubit.dart';
import 'package:namaa/core/welcome/logic/welcome_state.dart';
import 'package:namaa/core/welcome/stage/welcome_scope.dart';
import 'package:namaa/core/welcome/stage/welcome_words.dart';
import 'package:namaa/core/welcome/welcome_page.dart';
import 'package:namaa/foundation/settings/device_settings_cubit.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:namaa/main.dart' as app;
import 'package:shared_preferences/shared_preferences.dart';

/// The real app, which says where its things are and what it sees. The hand
/// that plays it is outside, in `hand.mjs`: a real finger, mouse or keyboard of
/// the system. Only the iPhone of the simulator has none, so there the touches
/// come from here.
final _control = Platform.environment.containsKey('CHECK_PORT')
    ? 'http://127.0.0.1:${Platform.environment['CHECK_PORT']}'
    : const String.fromEnvironment('CHECK_CONTROL');
final _device =
    Platform.environment['CHECK_NAME'] ??
    const String.fromEnvironment('CHECK_DEVICE');
final _mobile = Platform.isAndroid || Platform.isIOS;

final _c = LiveWidgetController(WidgetsBinding.instance);
final _since = Stopwatch()..start();
final _slow = <String, List<int>>{};
var _errors = 0;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Also waits until the system lets the app reach this computer.
  final [run, language, theme] = (await _run()).split(' ');
  if (run != 'after') await SharedPreferencesAsync().clear();
  _since.reset();
  final size = PlatformDispatcher.instance.views.firstOrNull?.physicalSize;
  await _say(
    'the app starts, $size, ${WidgetsBinding.instance.lifecycleState}',
  );
  await app.main();
  await _say('the app started, ${WidgetsBinding.instance.lifecycleState}');
  await WidgetsBinding.instance.endOfFrame;
  _listen();
  try {
    await _settle(language, theme);
    switch (run) {
      case 'play':
        await _play();
      case 'after':
        await _after();
      case 'alone':
        await _alone();
      case 'first':
        await _until(() => _now.awakePlant, 'the plant is awake');
      case 'still':
        await _stillStory();
      default:
        await _only(int.parse(run));
    }
    _frames();
    await _say(_errors == 0 ? 'CHECK END' : 'CHECK FAILED: $_errors errors');
  } on Object catch (e, stack) {
    await _picture('failed');
    await _say('CHECK FAILED: $e\n${_state()}\n$stack');
  }
}

String _state() => find.byType(WelcomeScope).evaluate().isEmpty
    ? 'Welcome is not on the screen'
    : '$_now';

void _listen() {
  final before = FlutterError.onError;
  FlutterError.onError = (details) {
    _errors++;
    unawaited(_say('ERROR ${details.exceptionAsString()}\n${details.stack}'));
    before?.call(details);
  };
  final other = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (error, stack) {
    _errors++;
    unawaited(_say('ERROR $error\n$stack'));
    return other?.call(error, stack) ?? true;
  };
  WidgetsBinding.instance.addTimingsCallback((frames) {
    if (find.byType(WelcomeScope).evaluate().isEmpty) return;
    final of = _slow.putIfAbsent(_now.scene.name, () => []);
    for (final frame in frames) {
      of.add(frame.totalSpan.inMilliseconds);
    }
  });
}

void _frames() {
  for (final MapEntry(key: scene, value: all) in _slow.entries) {
    all.sort();
    final late = all.where((ms) => ms > 34).length;
    unawaited(
      _say(
        'frames of $scene: ${all.length}, middle ${all[all.length ~/ 2]} ms, '
        'over 34 ms $late, longest ${all.last} ms',
      ),
    );
  }
}

/// The app follows the system. Where the system of this computer has no such
/// setting, the app is told.
Future<void> _settle(String language, String theme) async {
  await _until(
    () =>
        find.byType(WelcomePage).evaluate().isNotEmpty ||
        find.byType(PlaceholderPage).evaluate().isNotEmpty ||
        find.byType(SignInPage).evaluate().isNotEmpty ||
        find.byType(NamaaButton).evaluate().isNotEmpty ||
        _since.elapsed.inSeconds > 10,
    'the first page',
  );
  final context = _c.element(find.byType(Navigator).first);
  final speaks = Localizations.localeOf(context).languageCode;
  final looks = Theme.of(context).brightness.name;
  final size = MediaQuery.sizeOf(context);
  final safe = MediaQuery.viewPaddingOf(context);
  await _say(
    'opened in $speaks and $looks after ${_since.elapsedMilliseconds} ms, '
    '${size.width} x ${size.height}, ratio ${MediaQuery.devicePixelRatioOf(context)}, '
    'safe ${safe.top} ${safe.bottom}, '
    'motion ${MediaQuery.disableAnimationsOf(context) ? 'reduced' : 'full'}',
  );
  if (speaks == language && looks == theme) return;
  await dependencies<DeviceSettingsCubit>().change(
    (now) => now.copyWith(
      language: language,
      theme: theme == 'dark' ? ThemeMode.dark : ThemeMode.light,
    ),
  );
  await _say('NOTE the system did not give $language $theme, the app was told');
}

WelcomeParts get _parts =>
    _c.widget<WelcomeScope>(find.byType(WelcomeScope)).parts;
WelcomeCubit get _cubit => _parts.cubit;
WelcomeState get _now => _cubit.state;
NamaaStrings get _strings =>
    NamaaStrings.of(_c.element(find.byType(WelcomeScope)));

Offset _piece(WelcomePiece piece) => _parts.stageBox!.localToGlobal(
  _parts.world.pieces[piece]!.pose.rect.center,
);
Offset _place(WelcomePiece piece) =>
    _parts.stageBox!.localToGlobal(_parts.world.plan.inPlace(piece).center);
Offset get _plant => _parts.stageBox!.localToGlobal(_parts.world.plan.center);
Offset _middle(GlobalKey key) {
  final box = key.currentContext!.findRenderObject()! as RenderBox;
  return box.localToGlobal(box.size.center(Offset.zero));
}

Finder _button(String label) => find.widgetWithText(NamaaButton, label);

/// The whole story, by hand.
final _scenes = [_thePlant, _pieces, _choose, _friends, _offline, _end];

Future<void> _play() async {
  // One that fails does not hide the ones after it.
  var failed = false;
  for (final scene in WelcomeScene.values) {
    // The simulator may take many seconds for one picture, and then the story
    // goes on alone. So there a scene is opened again, and it says so.
    for (var left = Platform.isIOS ? 3 : 1; left > 0; left--) {
      try {
        if (failed) _cubit.open(scene);
        failed = false;
        while (_now.scene != scene) {
          _cubit.open(scene);
        }
        await _scenes[scene.index]();
        break;
      } on Object catch (e, stack) {
        failed = true;
        if (left > 1) {
          await _say('AGAIN ${scene.name}: $e');
          continue;
        }
        _errors++;
        await _picture('failed-${scene.name}');
        await _say('FAILED ${scene.name}: $e\n${_state()}\n$stack');
      }
    }
  }
}

/// One scene alone.
Future<void> _only(int number) async {
  await _until(() => _now.awakePlant, 'the plant is awake');
  final scene = WelcomeScene.values[number];
  while (_now.scene != scene) {
    _cubit.open(scene);
  }
  await _scenes[number]();
}

Future<void> _thePlant() async {
  // 1. The plant.
  // On the simulator of iOS a first picture takes longer than the story waits.
  final fast = !Platform.isIOS;
  if (fast) {
    await _picture('01-seed');
    await _wait(700);
    await _picture('02-growing');
  }
  await _until(() => _now.hint == WelcomeHint.plant, 'the plant is awake');
  if (fast) {
    await _wait(500);
    await _picture('03-plant');
  }
  // Too early.
  if (!_now.done && _now.scene == WelcomeScene.plant) {
    await _on(expected: false);
    await _wait(120);
    _expect(_now.scene == WelcomeScene.plant, 'too early does not go on');
    if (fast) await _picture('05-too-early');
  }
  await _tap(_plant + const Offset(20, 0));
  await _mine(() => _now.pokes >= 1, 'the plant feels the touch');
  await _ok('the plant feels the touch, at ${_since.elapsedMilliseconds} ms');
  if (_mobile) {
    await _hand('tilt 6 7 4');
    await _wait(500);
    await _picture('06-tilted');
    await _hand('tilt 0 7 7');
  } else {
    await _hand('move ${_xy(_plant + const Offset(130, 40))}');
    await _wait(500);
    await _picture('06-leaning');
  }
  await _tap(_plant - const Offset(20, 0));
  await _until(() => _now.done, 'the plant is done');
  await _wait(700);
  await _picture('07-plant-done');
  await _press(_strings.welcomeContinue);
  await _scene(WelcomeScene.pieces);
  await _ok('the plant');

  // Back, and on again.
  await _wait(600);
  await _back();
  await _scene(WelcomeScene.plant);
  await _wait(500);
  await _on();
  await _scene(WelcomeScene.pieces);
  await _ok('back goes a scene back, and on again');
}

Future<void> _pieces() async {
  // 2. The pieces.
  await _until(() => _now.hint == WelcomeHint.pieces, 'what to do');
  await _wait(700);
  await _picture('08-loose');
  const first = WelcomePiece.money;
  if (_mobile) {
    await _tap(_piece(first));
    await _until(() => !_now.loose.contains(first), 'a touched piece');
    await _drag(_piece(WelcomePiece.training), _piece(WelcomePiece.dates), 700);
    await _until(() => _now.loose.length <= 6, 'a finger over the pieces');
    await _wait(500);
    await _picture('09-some');
    await _shakeOrPress(_strings.welcomeHintPhonePiecesShake);
  } else {
    final from = _piece(first), to = _place(first);
    await _hand('pull ${_xy(from)} ${_xy(Offset.lerp(from, to, 0.93)!)} 500');
    await _until(() => _parts.world.near.value, 'the piece is near');
    await _wait(250);
    await _picture('09-dragged');
    await _hand('up ${_xy(Offset.lerp(from, to, 0.95)!)}');
    await _until(() => !_now.loose.contains(first), 'a dragged piece');
    await _hand('key space');
  }
  await _until(() => _now.done, 'all pieces are in place');
  await _wait(1500);
  await _picture('10-in-place');
  await _on();
  await _scene(WelcomeScene.choose);
  await _ok('the pieces');
}

Future<void> _choose() async {
  // 3. Choosing.
  await _until(() => _now.hint == WelcomeHint.choose, 'what to do');
  await _wait(500);
  if (!_mobile) {
    await _hand('move ${_xy(_piece(WelcomePiece.reading))}');
    await _wait(400);
  }
  await _picture('11-choose');
  const wanted = [WelcomePiece.tasks, WelcomePiece.worship, WelcomePiece.dates];
  for (final piece in wanted) {
    await _pick(
      () => _mobile || piece != wanted.last
          ? _tap(_piece(piece))
          : _hand('key ${WelcomePiece.numbered.indexOf(piece) + 1}'),
      () => _now.chosen.contains(piece),
      '$piece is chosen',
    );
  }
  await _wait(400);
  await _picture('12-chosen');
  await _until(() => _now.onlyChosen, 'only the chosen');
  await _wait(1100);
  await _picture('13-only-chosen');
  if (_mobile) {
    await _shakeOrPress(_strings.welcomeHintPhoneChooseShake, gone: true);
  } else {
    await _hand('key space');
  }
  await _wait(300);
  await _until(() => _now.onlyChosen, 'something was chosen', 12);
  await _on();
  await _scene(WelcomeScene.friends);
  await _ok('choosing');
}

Future<void> _friends() async {
  // 4. Friends and the race.
  await _until(() => _now.hint == WelcomeHint.friends, 'what to do');
  await _wait(600);
  await _picture('14-friends');
  if (_mobile) {
    await _pick(
      () => _tap(_middle(_parts.avatars[WelcomeRacer.sara]!)),
      () => _now.friends.contains(WelcomeRacer.sara),
      'a friend',
    );
    await _tap(_middle(_parts.avatars[WelcomeRacer.marwan]!));
  } else {
    await _pick(
      () => _tap(_middle(_parts.avatars[WelcomeRacer.sara]!)),
      () => _now.friends.contains(WelcomeRacer.sara),
      'a friend',
    );
    await _hand('key 2');
  }
  await _mine(() => _now.friends.length == 2, 'two friends');
  await _wait(700);
  await _picture('15-two-friends');
  final race = _piece(WelcomePiece.training);
  if (_mobile) {
    await _hold(race, 3300);
  } else {
    await _hand('keys space 15 110');
  }
  await _until(() => (_now.race[WelcomeRacer.me] ?? 0) > 0.3, 'running');
  await _picture('16-race');
  await _until(() => _now.winner != null, 'the race ends');
  await _picture('17-end-of-race');
  await _say('the winner is ${_now.winner!.name}');
  // One step and then nothing: a friend wins.
  await _wait(5000);
  final winner = _now.winner;
  _expect(winner != null, 'the race ended once');
  await _tap(race);
  await _until(() => _now.winner == null, 'another race');
  await _until(() => _now.winner != null, 'a friend wins', 12);
  _expect(_now.winner != WelcomeRacer.me, 'a friend wins');
  await _wait(700);
  await _picture('18-lost');
  if (Platform.isAndroid) {
    await _wait(1000);
    await _hand('shake 3');
    await _until(() => _now.race.isNotEmpty, 'a shake is a step');
    await _until(() => _now.winner != null, 'the race of the shakes', 12);
    await _ok('shaking runs');
  }
  await _on();
  await _scene(WelcomeScene.offline);
  await _ok('friends and the race');
}

Future<void> _offline() async {
  // 5. No internet.
  await _until(() => _now.hint == WelcomeHint.tick, 'what to do');
  await _wait(600);
  await _picture('19-offline');
  await _pick(
    () => _tap(_middle(_parts.here[1])),
    () => _now.here[1] && !_now.online,
    'a task waits',
  );
  await _wait(700);
  await _picture('20-waiting');
  if (Platform.isAndroid) {
    // The device itself loses its connection and finds it again.
    await _hand('net off');
    await _wait(2500);
    _expect(!_now.online, 'still without internet');
    await _hand('net on');
    // Touches keep the scene from ending itself.
    for (var i = 0; i < 14 && !_now.online; i++) {
      await _tap(_middle(_parts.here[2]));
      await _wait(1500);
    }
    _expect(_now.online, 'the device is connected again');
    await _ok('the sign follows the connection of the device');
  } else if (_mobile) {
    await _tap(_middle(_parts.internet));
  } else {
    await _hand('key space');
  }
  await _until(() => _now.online, 'the internet is back');
  await _wait(250);
  await _picture('21-sending');
  await _until(() => _now.done, 'all arrived');
  await _wait(700);
  await _picture('22-arrived');
  await _on();
  await _scene(WelcomeScene.end);
  await _ok('no internet');
}

Future<void> _end() async {
  // 6. The end.
  await _wait(1000);
  await _picture('23-gathering');
  await _until(() => _now.awakePlant, 'the start button is ready');
  await _wait(1500);
  await _picture('24-end');
  await _corners();
  final round = _now.round, before = _language;
  await _tap(_c.getCenter(find.byType(WelcomeLanguage)));
  await _until(() => _language != before, 'the other language');
  _expect(_now.round == round, 'the scene goes on in the other language');
  await _wait(900);
  await _picture('24-other-language');
  await _corners();
  await _tap(_c.getCenter(find.byType(WelcomeLanguage)));
  await _until(() => _language == before, 'the first language');
  await _ok('the language changes in the scene');
  if (_mobile) await _upright('in Welcome', turns: false);
  final angle = _parts.world.orbit.angle;
  final side = _parts.world.orbit.radius.width;
  await _drag(
    _plant + Offset(side, 0),
    _plant + Offset(side * 0.3, side * 0.95),
    500,
  );
  await _wait(300);
  await _say(
    'the circle turned by ${(_parts.world.orbit.angle - angle).toStringAsFixed(2)}',
  );
  await _wait(1500);
  if (_mobile) {
    await _press(_strings.welcomeStart);
  } else {
    await _hand('key enter');
  }
  await _until(() => _now.leaving, 'the start button');
  _expect(
    dependencies<DeviceSettingsCubit>().state.welcomePassed,
    'it counts as passed at once',
  );
  await _picture('25-leaving');
  await _until(
    () => find.byType(SignInPage).evaluate().isNotEmpty,
    'the page after Welcome',
  );
  // The plant becomes a seed, hops, and lands in its pot.
  for (var i = 0; i < 4; i++) {
    await _picture('26-opening-$i');
    await _wait(250);
  }
  await _until(
    () => find.byType(WelcomePage).evaluate().isEmpty,
    'Welcome is gone',
  );
  await _wait(3000);
  _expect(
    find
        .text(
          NamaaStrings.of(_c.element(find.byType(SignInPage)))
              .accountCreateTitle,
        )
        .evaluate()
        .isNotEmpty,
    'the words of the page',
  );
  await _picture('27-after');
  await _ok('the end, and the page after it');
  if (_mobile) await _upright('after Welcome', turns: true);
}

/// After Start the app opens without Welcome.
Future<void> _after() async {
  await _wait(5000);
  _expect(find.byType(WelcomePage).evaluate().isEmpty, 'no Welcome any more');
  await _picture('28-next-start');
  await _ok('Welcome does not come back');
}

/// Nobody touches it.
Future<void> _alone() async {
  // Listened to: a scene may pass while a picture is taken.
  final seen = {_now.scene};
  _cubit.stream.listen((state) => seen.add(state.scene));
  final said = <WelcomeScene>{};
  var n = 0;
  final from = _since.elapsedMilliseconds;
  while (_now.scene != WelcomeScene.end || !_now.awakePlant) {
    if (_since.elapsedMilliseconds - from > 110000) {
      throw StateError('the story does not go on alone');
    }
    if (said.add(_now.scene)) {
      await _say(
        'alone: ${_now.scene.name} at ${_since.elapsedMilliseconds ~/ 100 / 10} s',
      );
    }
    if (_now.hand != null && n < 14) {
      await _picture('30-alone-${'${n++}'.padLeft(2, '0')}');
      await _wait(1200);
    }
    await _wait(60);
  }
  _expect(seen.length == 6, 'all six scenes');
  await _ok('it plays by itself in ${_since.elapsedMilliseconds ~/ 1000} s');
}

/// With less motion.
Future<void> _stillStory() async {
  // A slow device shows its first picture later than it draws it.
  final shown = Platform.isAndroid ? 5000 : 600;
  await _wait(shown);
  _expect(_cubit.still, 'the app hears that motion is reduced');
  await _picture('40-still-plant');
  _expect(_now.done, 'the first scene is done');
  await _press(_strings.welcomeContinue);
  await _scene(WelcomeScene.pieces);
  await _wait(shown);
  await _picture('41-still-pieces');
  await _press(_strings.welcomeContinue);
  await _scene(WelcomeScene.choose);
  for (final scene in [
    WelcomeScene.friends,
    WelcomeScene.offline,
    WelcomeScene.end,
  ]) {
    await _until(() => _now.done, 'the scene ends itself', 15);
    await _wait(300);
    await _press(_strings.welcomeContinue);
    await _scene(scene);
  }
  await _wait(500);
  await _picture('42-still-end');
  await _press(_strings.welcomeStart);
  await _until(
    () => find.byType(WelcomePage).evaluate().isEmpty,
    'the page after Welcome',
  );
  await _ok('with less motion');
}

/// What lies at the edges: the language, and the buttons of the window.
Future<void> _corners() async {
  final language = _c.getRect(find.byType(WelcomeLanguage));
  final buttons = find.byType(NamaaWindowButtons);
  if (buttons.evaluate().isNotEmpty) {
    final its = _c.getRect(buttons);
    _expect(!language.overlaps(its), 'beside the buttons of the window');
    _expect(
      (language.center.dy - its.center.dy).abs() < 1,
      'on the line of the buttons',
    );
  }
  await _say('the language is at ${_edges(language)}');
  if (Platform.isMacOS) {
    // As "x y width height" each, inside the window.
    final answer = await _hand('buttons');
    await _say('the buttons of the Mac are at $answer');
    for (final part in answer.trim().split(',')) {
      final [x, y, w, h] = part.trim().split(' ').map(double.parse).toList();
      final its = Rect.fromLTWH(x, y, w, h);
      _expect(
        !language.inflate(4).overlaps(its),
        'nothing under ${_edges(its)}',
      );
      for (final e in find.byType(NamaaButton).hitTestable().evaluate()) {
        final box = e.renderObject! as RenderBox;
        final at = box.localToGlobal(Offset.zero) & box.size;
        _expect(!at.overlaps(its), 'no button under ${_edges(its)}');
      }
    }
  }
}

String _edges(Rect it) =>
    '${it.left.round()}-${it.right.round()} x ${it.top.round()}-${it.bottom.round()}';

/// A phone stays upright in Welcome only. A tablet turns as it likes.
Future<void> _upright(String where, {required bool turns}) async {
  Size size() => MediaQuery.sizeOf(_c.element(find.byType(Navigator).first));
  final tablet = size().shortestSide >= 600;
  if (await _hand('turn side') == 'no') return;
  await _wait(3500);
  final side = size().width > size().height;
  await _say('turned $where: ${size().width} x ${size().height}');
  if (side) await _picture('50-side-${where.split(' ').first}');
  await _hand('turn up');
  await _wait(2500);
  _expect(side == (turns || tablet), 'turning $where');
  await _ok('turning the device $where');
}

String get _language =>
    Localizations.localeOf(_c.element(find.byType(WelcomeScope))).languageCode;
bool get _rtl => _language == 'ar';

Future<void> _scene(WelcomeScene scene) =>
    _until(() => _now.scene == scene, '$scene');

/// Goes on as people do on this kind of device.
Future<void> _on({bool expected = true}) async {
  final box = MediaQuery.sizeOf(_c.element(find.byType(WelcomeScope)));
  if (!_mobile) {
    await _hand('key ${expected ? 'enter' : 'down'}');
    return;
  }
  // Over the words, where nothing of the stage takes it.
  final y = _c.getCenter(find.byType(WelcomeTitle).at(_now.scene.index)).dy;
  final a = Offset(box.width * 0.3, y), b = Offset(box.width * 0.75, y + 6);
  await _drag(_rtl ? a : b, _rtl ? b : a, 200);
}

Future<void> _back() async {
  if (Platform.isAndroid) {
    await _hand('back');
  } else if (_mobile) {
    final box = MediaQuery.sizeOf(_c.element(find.byType(WelcomeScope)));
    final y = _c.getCenter(find.byType(WelcomeTitle).at(_now.scene.index)).dy;
    final a = Offset(box.width * 0.3, y), b = Offset(box.width * 0.75, y);
    await _drag(_rtl ? b : a, _rtl ? a : b, 200);
  } else {
    await _hand('scroll -1 ${_xy(_plant)}');
  }
}

Future<void> _press(String label) async {
  await _until(() => _button(label).hitTestable().evaluate().isNotEmpty, label);
  await _tap(_c.getCenter(_button(label).hitTestable().first));
}

/// Shakes the phone. An iPhone of the simulator cannot be shaken, so the words
/// that offer it are pressed, which do the same.
Future<void> _shakeOrPress(String words, {bool gone = false}) async {
  if (Platform.isAndroid) {
    await _hand('shake 8');
    await _until(() => gone ? !_now.onlyChosen : _now.loose.isEmpty, 'a shake');
    return _ok('a real shake is felt');
  }
  if (gone) return _cubit.wholeScene();
  await _tap(_c.getCenter(find.text(words).hitTestable().first));
}

double get _ratio => Platform.isAndroid || Platform.isWindows
    ? _c.binding.platformDispatcher.views.first.devicePixelRatio
    : 1;
String _xy(Offset at) =>
    '${(at.dx * _ratio).round()} ${(at.dy * _ratio).round()}';

Future<void> _tap(Offset at) async {
  if (!Platform.isIOS) {
    await _hand('tap ${_xy(at)}');
    return;
  }
  await _finger([at], 60);
}

Future<void> _drag(Offset from, Offset to, int ms) async {
  if (!Platform.isIOS) {
    await _hand('drag ${_xy(from)} ${_xy(to)} $ms');
    return;
  }
  await _finger([
    for (var i = 0; i <= 14; i++) Offset.lerp(from, to, i / 14)!,
  ], ms);
}

Future<void> _hold(Offset at, int ms) async {
  if (!Platform.isIOS) {
    await _hand('hold ${_xy(at)} $ms');
    return;
  }
  unawaited(_finger([at], ms));
}

var _fingers = 900;
Future<void> _finger(List<Offset> way, int ms) async {
  // Not a gesture of the tests: that one allows nothing beside it, and a long
  // press goes on while the check looks.
  final finger = TestPointer(++_fingers);
  final send = GestureBinding.instance.handlePointerEvent;
  send(finger.down(way.first, timeStamp: _since.elapsed));
  final each = Duration(milliseconds: ms ~/ way.length);
  for (final at in way.skip(1)) {
    await Future<void>.delayed(each);
    send(finger.move(at, timeStamp: _since.elapsed));
  }
  await Future<void>.delayed(each);
  send(finger.up(timeStamp: _since.elapsed));
}

Future<void> _wait(int ms) => Future.delayed(Duration(milliseconds: ms));

/// On a slow device the story may have chosen it just before, and then a touch
/// leaves it, as it should. One more chooses it.
Future<void> _pick(
  Future<void> Function() touch,
  bool Function() it,
  String what,
) async {
  for (var i = 0; i < 2 && !(it() && _now.touched); i++) {
    final before = it();
    await touch();
    await _until(() => it() != before, '$what, touch $i', 4);
  }
  await _mine(it, what);
}

/// The user did it. After six seconds the story does the same by itself, which
/// proves nothing about touches.
Future<void> _mine(bool Function() it, String what) async {
  await _until(it, what, 4);
  _expect(_now.touched, 'the user did it: $what');
}

Future<void> _until(bool Function() it, String what, [int seconds = 9]) async {
  // The simulator draws with no graphics card.
  if (Platform.isIOS) seconds *= 3;
  final from = _since.elapsedMilliseconds;
  while (!it()) {
    if (_since.elapsedMilliseconds - from > seconds * 1000) {
      throw StateError('never came: $what');
    }
    await _wait(25);
  }
}

void _expect(bool it, String what) {
  if (!it) throw StateError('not so: $what');
}

Future<void> _ok(String what) => _say('ok $what');

Future<String> _run() async {
  while (true) {
    try {
      final answer = await http
          .get(Uri.parse('$_control/run/$_device'))
          .timeout(const Duration(seconds: 5));
      if (answer.body.isNotEmpty) return answer.body.trim();
    } on Object {
      if (_since.elapsed.inSeconds > 120) rethrow;
    }
    await _wait(400);
  }
}

Future<String> _ask(String path, [String body = '']) async {
  final answer = await http
      .post(Uri.parse('$_control/$path/$_device'), body: body)
      .timeout(Duration(seconds: Platform.isIOS ? 150 : 45));
  if (answer.statusCode != 200) throw StateError('$path: ${answer.body}');
  return answer.body;
}

Future<String> _hand(String what) => _ask('hand', what);
Future<void> _picture(String name) => _ask('picture', name);
Future<void> _say(String what) => _ask('say', what);

extension on Element {
  String get words => NamaaStrings.of(this).accountCreateText;
}
