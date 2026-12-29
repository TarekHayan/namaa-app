import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart' hide expect;
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/dependencies.dart';
import 'package:namaa/app/navigation/placeholder_page.dart';
import 'package:namaa/app/widgets/namaa_button.dart';
import 'package:namaa/app/widgets/namaa_link.dart';
import 'package:namaa/core/sign_in/logic/sign_in_cubit.dart';
import 'package:namaa/core/sign_in/logic/sign_in_state.dart';
import 'package:namaa/core/sign_in/stage/account_stage.dart';
import 'package:namaa/core/welcome/logic/welcome_state.dart';
import 'package:namaa/core/welcome/stage/welcome_scope.dart';
import 'package:namaa/core/welcome/welcome_page.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/account/password_rule.dart';
import 'package:namaa/foundation/sync/sync_cubit.dart';
import 'package:namaa/foundation/settings/device_settings_cubit.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:namaa/main.dart' as app;
import 'package:shared_preferences/shared_preferences.dart';

/// The real app against a small server beside it: an account is made, signed
/// out of, signed into and recovered. The hand that presses and types is
/// outside, in `hand.mjs`. Only the simulator of iOS has none, so there the
/// touches come from here.
final _control = Platform.environment.containsKey('CHECK_PORT')
    ? 'http://127.0.0.1:${Platform.environment['CHECK_PORT']}'
    : const String.fromEnvironment('CHECK_CONTROL');
final _device =
    Platform.environment['CHECK_NAME'] ??
    const String.fromEnvironment('CHECK_DEVICE');
const _server = String.fromEnvironment('NAMAA_SERVER_URL');
final _mobile = Platform.isAndroid || Platform.isIOS;

final _c = LiveWidgetController(WidgetsBinding.instance);
final _since = Stopwatch()..start();
final _slow = <String, List<int>>{};
var _errors = 0;

/// Each run has its own accounts.
late final String _name;
String get _email => '$_name@example.com';
const _first = 'first1-secret', _second = 'second2@secret';

/// In the public list of leaked passwords, and longer than the server takes.
const _leaked = 'Password1!';
final _long = 'a1-${'x' * 70}';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Also waits until the system lets the app reach this computer.
  final all = await _run();
  final [run, language, theme] = all.split(' ');
  _name = all.replaceAll(' ', '-');
  if (run != 'after') await SharedPreferencesAsync().clear();
  _since.reset();
  await app.main();
  await WidgetsBinding.instance.endOfFrame;
  _listen();
  try {
    // The account got the other language at the end of the run before.
    final before = language == 'ar' ? 'en' : 'ar';
    await _settle(run == 'after' ? before : language, theme);
    switch (run) {
      case 'all':
        await _all();
      case 'after':
        await _after();
      case 'waiting':
        await _waiting();
      case 'still':
        await _still();
      default:
        throw StateError('unknown: $run');
    }
    _frames();
    await _say(_errors == 0 ? 'CHECK END' : 'CHECK FAILED: $_errors errors');
  } on Object catch (e, stack) {
    try {
      await _picture('failed');
    } on Object {
      // What failed matters more.
    }
    await _say('CHECK FAILED: $e\n${_where()}\n$stack');
  }
}

String _where() {
  final page = find.byType(AccountStage).evaluate();
  final account = dependencies<AccountCubit>().state.runtimeType;
  if (page.isEmpty) return 'no page of the account, $account';
  final state = _state;
  return '$account, ${state.screen}, busy ${state.busy}, news ${state.news}, '
      'message ${state.message}, email ${state.emailProblem}, '
      'password ${state.passwordProblem}';
}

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
    if (find.byType(AccountStage).evaluate().isEmpty) return;
    final of = _slow.putIfAbsent(_state.screen.name, () => []);
    for (final frame in frames) {
      of.add(
        frame.buildDuration.inMilliseconds +
            frame.rasterDuration.inMilliseconds,
      );
    }
  });
}

void _frames() {
  for (final MapEntry(key: screen, value: all) in _slow.entries) {
    all.sort();
    final late = all.where((ms) => ms > 34).length;
    unawaited(
      _say(
        'frames of $screen: ${all.length}, middle ${all[all.length ~/ 2]} ms, '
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
        find.byType(AccountStage).evaluate().isNotEmpty ||
        find.byType(PlaceholderPage).evaluate().isNotEmpty,
    'the first page',
    20,
  );
  final context = _c.element(find.byType(Navigator).first);
  final speaks = Localizations.localeOf(context).languageCode;
  final looks = Theme.of(context).brightness.name;
  final size = MediaQuery.sizeOf(context);
  await _say(
    'opened in $speaks and $looks after ${_since.elapsedMilliseconds} ms, '
    '${size.width} x ${size.height}, ratio ${MediaQuery.devicePixelRatioOf(context)}, '
    'motion ${MediaQuery.disableAnimationsOf(context) ? 'reduced' : 'full'}',
  );
  if (speaks == language && looks == theme) return;
  if (find.byType(PlaceholderPage).evaluate().isNotEmpty) {
    _expect(speaks == language, 'the app opens in the language of the account');
  }
  await dependencies<DeviceSettingsCubit>().change(
    (now) => now.copyWith(
      language: language,
      theme: theme == 'dark' ? ThemeMode.dark : ThemeMode.light,
    ),
  );
  await _say('NOTE the system did not give $language $theme, the app was told');
}

SignInState get _state =>
    _c.element(find.byType(AccountStage)).read<SignInCubit>().state;
NamaaStrings get _strings =>
    NamaaStrings.of(_c.element(find.byType(Navigator).first));

/// Everything an account does, one after the other.
Future<void> _all() async {
  await _create();
  await _signOut('40');
  await _signIn();
  await _forgot();
  await _signOutOffline();
}

/// Welcome to the page of creating an account, with the plant on its way.
Future<void> _start() async {
  final welcome = _c
      .widget<WelcomeScope>(find.byType(WelcomeScope))
      .parts
      .cubit;
  // With less motion it never waits.
  if (!MediaQuery.disableAnimationsOf(_c.element(find.byType(WelcomeScope)))) {
    await _until(() => welcome.state.awakePlant, 'Welcome is awake', 20);
  }
  while (welcome.state.scene != WelcomeScene.end) {
    welcome.open(WelcomeScene.end);
    await _wait(50);
  }
  await _pressButton(_strings.welcomeStart);
  await _until(
    () => find.byType(AccountStage).evaluate().isNotEmpty,
    'the page of the account',
  );
}

Future<void> _create() async {
  await _start();
  await _at(SignInScreen.create);
  await _wait(1500);
  await _picture('01-create');

  // Pressed with nothing written.
  await _press('main_button');
  await _until(() => _state.emailProblem != null, 'an email is asked for');
  await _wait(700);
  await _picture('02-empty');

  await _write('field_email', _email);
  if (Platform.isAndroid) {
    final keyboard = await _hand('keyboard');
    await _say('the keyboard is $keyboard');
  }
  await _picture('03-email');
  await _sizes();
  await _refused(
    'short-one',
    {PasswordRule.length, PasswordRule.symbol},
    PasswordProblem.incomplete,
    '03a-incomplete',
  );
  await _refused(_leaked, _all3, PasswordProblem.leaked, '03b-leaked');
  await _refused(_long, _all3, PasswordProblem.long, '03c-long');
  await _write('field_password', _first, clear: true);
  await _wait(900);
  await _picture('04-password');
  _expect(_state.metRules.length == 3, 'all three rules are met');
  _expect(_state.passwordProblem == null, 'writing takes the problem away');
  _expect(_state.email == _email, 'the email arrives as it was typed');
  _expect(_state.letters == _first.length, 'the password, too');

  // To signing in and back: the email goes along, the password does not.
  if (_mobile) await _hideKeyboard();
  await _press('bottom_line', link: true);
  await _at(SignInScreen.signIn);
  await _wait(1300);
  await _picture('05-sign-in-with-email');
  _expect(_text('field_email') == _email, 'the email goes along');
  _expect(_text('field_password').isEmpty, 'the password does not');
  if (Platform.isAndroid) {
    if (await _hand('keyboard') == 'shown') await _hand('back');
    await _wait(500);
    await _hand('back');
  } else {
    // The keyboard covers it on a phone.
    if (_mobile) await _hideKeyboard();
    await _press('bottom_line', link: true);
  }
  await _at(SignInScreen.create);
  await _wait(1300);
  _expect(_text('field_email') == _email, 'and back');
  await _ok('moving between the two');

  await _write('field_password', _first);
  if (_mobile) {
    await _hideKeyboard();
    await _press('main_button');
  } else {
    await _hand('key enter');
  }
  await _at(SignInScreen.code);
  await _wait(1500);
  await _picture('06-code');
  final code = await _codeOf('signup');
  await _typeCode(code == '000000' ? '111111' : '000000');
  await _until(() => _state.message == CodeMessage.wrong, 'a wrong code');
  await _wait(700);
  await _picture('07-wrong-code');
  // The boxes take nothing until the wrong digits are gone.
  await _wait(400);
  await _typeCode(code);
  await _in('08');
  await _ok('an account is made');
}

final _all3 = {...PasswordRule.values};

/// A new password that is not taken, and what is said about it.
Future<void> _refused(
  String password,
  Set<PasswordRule> met,
  PasswordProblem problem,
  String picture,
) async {
  await _write('field_password', password, clear: true);
  await _wait(700);
  await _picture('$picture-written');
  _expect(
    _state.metRules.length == met.length && _state.metRules.containsAll(met),
    'the rules of $picture: ${_state.metRules}',
  );
  if (_mobile) await _hideKeyboard();
  await _press('main_button');
  await _until(() => _state.passwordProblem == problem, picture, 15);
  await _wait(900);
  await _picture(picture);
  _expect(_state.screen == SignInScreen.create, '$picture stays here');
  await _ok(picture);
}

/// The form of an iPad, and the language on a low phone, with the keyboard.
Future<void> _sizes() async {
  final view = MediaQuery.of(_c.element(find.byType(AccountStage)));
  final field = _c.getRect(find.byKey(const Key('field_email')).first);
  final keyboard = view.viewInsets.bottom;
  final language = find
      .byKey(const Key('language_button'))
      .hitTestable()
      .evaluate()
      .isNotEmpty;
  await _say(
    'sizes: page ${view.size.width} x ${view.size.height}, keyboard '
    '$keyboard, form ${field.left} to ${field.right}, language '
    '${language ? 'shows' : 'is away'}',
  );
  if (!_mobile) return;
  if (view.size.width > 552) {
    _expect((field.width - 520).abs() < 1, 'the form is 520 wide');
    _expect((field.center.dx - view.size.width / 2).abs() < 1, 'in the middle');
  }
  if (keyboard > 0) {
    _expect(language == view.size.height > 680, 'the language on a low phone');
  }
  if (keyboard > 0 && view.size.height <= 680) {
    await _hideKeyboard();
    final from = _since.elapsedMilliseconds;
    await _until(() => _shows('language_button'), 'the language is back');
    await _say(
      'the language is back, ${_since.elapsedMilliseconds - from} ms later',
    );
    await _picture('03-language-back');
  }
}

/// The code was taken: getting ready, and then the app.
Future<void> _in(String number) async {
  await _until(
    () =>
        find.byType(AccountStage).evaluate().isEmpty ||
        _state.screen == SignInScreen.ready,
    'it goes on',
    15,
  );
  await _picture('$number-ready');
  await _opened();
  await _picture('$number-in');
}

Future<void> _opened() async {
  await _until(
    () => find.byType(PlaceholderPage).evaluate().isNotEmpty,
    'the app opens',
    20,
  );
  await _wait(1200);
  _expect(
    dependencies<AccountCubit>().state is SignedIn,
    'the account is open',
  );
  _expect(
    find.byType(AccountStage).evaluate().isEmpty,
    'the page of the account is gone',
  );
}

/// With all saved.
Future<void> _signOut(String number) async {
  final spoken = _language;
  await _press('placeholder_out');
  await _until(() => _shows('sign_out_message'), 'the question');
  await _wait(1200);
  await _picture('$number-question');
  if (Platform.isAndroid) {
    await _hand('back');
  } else if (_mobile) {
    await _press('sign_out_stay');
  } else {
    await _hand('key esc');
  }
  await _until(() => !_shows('sign_out_message'), 'staying');
  await _wait(900);
  _expect(
    dependencies<AccountCubit>().state is SignedIn,
    'staying keeps the account open',
  );
  await _press('placeholder_out');
  await _until(() => _shows('sign_out_message'), 'the question again');
  await _wait(900);
  await _press('sign_out_yes');
  await _wait(700);
  await _picture('$number-leaving');
  await _at(SignInScreen.signIn, 12);
  await _wait(1800);
  await _picture('$number-out');
  _expect(_text('field_email').isEmpty, 'nothing of the account stays');
  _expect(dependencies<AccountCubit>().state is SignedOut, 'signed out');
  _expect(_language == spoken, 'the language stays');
  await _ok('signing out');
}

Future<void> _signIn() async {
  await _write('field_email', _email);
  await _write('field_password', 'not-the-one');
  if (_mobile) await _hideKeyboard();
  await _press('main_button');
  await _until(() => _state.news == SignInNews.wrong, 'a wrong password');
  await _wait(900);
  await _picture('10-wrong');

  // The internet goes.
  await _hand('net off');
  await _write('field_password', _first, clear: true);
  if (_mobile) await _hideKeyboard();
  await _press('main_button');
  await _until(() => _state.news == SignInNews.offline, 'no internet', 40);
  await _wait(900);
  await _picture('11-offline');
  await _hand('net on');
  await _press('main_button');
  await _in('12');
  await _ok('signing in');
}

Future<void> _forgot() async {
  await _signOut('41');
  await _press('forgot_link', link: true);
  await _at(SignInScreen.forgot);
  await _wait(1500);
  await _picture('20-forgot');
  await _write('field_email', _email);
  if (_mobile) await _hideKeyboard();
  await _press('main_button');
  await _at(SignInScreen.code);
  await _wait(1500);
  await _picture('21-forgot-code');
  await _typeCode(await _codeOf('recovery'));
  await _at(SignInScreen.newPassword, 12);
  await _wait(1800);
  await _picture('22-new-password');
  await _write('field_password', _second);
  await _wait(700);
  await _picture('23-new-password-written');
  if (_mobile) await _hideKeyboard();
  await _press('main_button');
  await _in('24');
  await _ok('a forgotten password');
}

/// Something unsent, and no server.
Future<void> _signOutOffline() async {
  await _hand('net off');
  final account = dependencies<AccountCubit>().state as SignedIn;
  await account.account.settings.setLanguage(_language == 'ar' ? 'en' : 'ar');
  await _until(() => account.account.sync.state.unsent > 0, 'one unsent');
  await _until(
    () => account.account.sync.state.stage == SyncStage.waiting,
    'the server is gone',
    40,
  );
  await _wait(600);
  await _press('placeholder_out');
  await _until(() => _shows('sign_out_message'), 'the question');
  await _wait(1200);
  await _picture('42-offline-question');
  await _hand('net on');
  await _press('sign_out_stay');
  await _until(() => !_shows('sign_out_message'), 'staying');
  await _until(() => account.account.sync.state.unsent == 0, 'it is sent', 70);
  await _ok('what was unsent is sent when the internet is back');
}

/// The next time the app opens.
Future<void> _after() async {
  await _opened();
  _expect(find.byType(WelcomePage).evaluate().isEmpty, 'no Welcome');
  await _picture('30-next-start');
  await _ok('the app opens signed in');

  // The server ends the session, as it does when the password changes on
  // another device.
  final spoken = _language;
  final account = (dependencies<AccountCubit>().state as SignedIn).account;
  await http.post(
    Uri.parse('$_server/admin/auth'),
    body: jsonEncode({'forget': account.id}),
  );
  await account.sync.tryNow();
  await _at(SignInScreen.signIn, 15);
  await _wait(1800);
  _expect(_state.safety, 'it says that the account was closed for safety');
  await _picture('70-ended-by-server');
  _expect(_language == spoken, 'the language stays, also then');
  await _write('field_email', _email.replaceFirst('after', 'all'));
  await _write('field_password', _second);
  if (_mobile) await _hideKeyboard();
  await _press('main_button');
  await _in('71');
  await _ok('an ended session, and signing in again');
}

/// A first sign-in whose data does not arrive.
Future<void> _waiting() async {
  await _start();
  await _at(SignInScreen.create);
  await _wait(1200);
  await _write('field_email', _email);
  await _write('field_password', _first);
  if (_mobile) await _hideKeyboard();
  await _press('main_button');
  await _at(SignInScreen.code);
  await _wait(1200);
  final code = await _codeOf('signup');
  await _hand('net rpc');
  await _typeCode(code);
  await _at(SignInScreen.ready, 15);
  await _wait(400);
  await _picture('50-arriving');
  await _until(() => _shows('ready_again_offline'), 'it says so', 60);
  await _wait(1200);
  await _picture('51-no-internet');
  await _hand('net on');
  await _press('ready_again_offline');
  await _opened();
  await _ok('the data arrives when the internet is back');
}

/// With less motion.
Future<void> _still() async {
  final context = _c.element(find.byType(Navigator).first);
  _expect(MediaQuery.disableAnimationsOf(context), 'motion is reduced');
  await _start();
  await _at(SignInScreen.create);
  await _wait(600);
  await _picture('60-still-create');
  await _write('field_email', _email);
  await _write('field_password', _first);
  if (_mobile) await _hideKeyboard();
  await _press('main_button');
  await _at(SignInScreen.code);
  await _typeCode(await _codeOf('signup'));
  await _opened();
  await _picture('61-still-in');
  await _ok('with less motion');
}

String get _language =>
    Localizations.localeOf(_c.element(find.byType(Navigator).first))
        .languageCode;

Future<void> _at(SignInScreen screen, [int seconds = 9]) => _until(
  () =>
      find.byType(AccountStage).evaluate().isNotEmpty &&
      _state.screen == screen,
  '$screen',
  seconds,
);

/// What can be pressed: a screen that leaves is still in the tree.
Finder _keyed(String key) => find.byKey(Key(key)).hitTestable();
bool _shows(String key) => _keyed(key).evaluate().isNotEmpty;

Finder _input(String key) => find.descendant(
  of: find.byKey(Key(key)),
  matching: find.byType(EditableText),
);

String _text(String key) {
  final at = _keyed(key).evaluate();
  final field = at.isEmpty ? _input(key).evaluate().first : at.first;
  EditableText? found;
  void look(Element e) {
    if (e.widget case final EditableText text) found ??= text;
    e.visitChildren(look);
  }

  look(field);
  return found!.controller.text;
}

Future<void> _press(String key, {bool link = false}) async {
  Finder it() => link
      ? find
            .descendant(
              of: find.byKey(Key(key)),
              matching: find.byType(NamaaLink),
            )
            .hitTestable()
      : _keyed(key);
  Finder found() => it().evaluate().isEmpty && link ? _keyed(key) : it();
  await _until(() => found().evaluate().isNotEmpty, key);
  // Where it rests, not where it is on its way.
  // A slow phone draws a few times a second.
  Rect? before;
  var since = 0;
  await _until(() {
    if (found().evaluate().isEmpty) return false;
    final now = _c.getRect(found().first);
    if (now != before) since = _since.elapsedMilliseconds;
    before = now;
    return _since.elapsedMilliseconds - since > (_mobile ? 600 : 60);
  }, '$key rests');
  await _tap(before!.center);
}

Future<void> _pressButton(String label) async {
  Finder it() => find.widgetWithText(NamaaButton, label).hitTestable();
  await _until(() => it().evaluate().isNotEmpty, label, 20);
  await _wait(800);
  await _tap(_c.getCenter(it().first));
}

/// Types into a field, as the keyboard of the system does.
Future<void> _write(String key, String text, {bool clear = false}) async {
  await _press(key);
  await _until(
    () => FocusManager.instance.primaryFocus?.context != null,
    'the focus',
  );
  await _wait(_mobile ? 900 : 250);
  if (_text(key).isNotEmpty) _editing.clear();
  await _type(text);
  await _until(() => _text(key) == text, 'typed into $key: ${_text(key)}', 15);
}

TextEditingController get _editing {
  EditableTextState? it;
  FocusManager.instance.primaryFocus!.context!.visitAncestorElements((e) {
    if (e case StatefulElement(state: final EditableTextState state)) {
      it = state;
    }
    return it == null;
  });
  return it!.widget.controller;
}

Future<void> _type(String text) async {
  if (!Platform.isIOS) {
    await _hand('type $text');
    return;
  }
  // The simulator hears the keyboard of the Mac only when it is allowed to.
  EditableTextState? it;
  FocusManager.instance.primaryFocus!.context!.visitAncestorElements((e) {
    if (e case StatefulElement(state: final EditableTextState state)) {
      it = state;
    }
    return it == null;
  });
  for (var i = 0; i < text.length; i++) {
    final now = it!.textEditingValue.text + text[i];
    it!.userUpdateTextEditingValue(
      TextEditingValue(
        text: now,
        selection: TextSelection.collapsed(offset: now.length),
      ),
      SelectionChangedCause.keyboard,
    );
    await _wait(40);
  }
}

Future<void> _typeCode(String code) async {
  bool taken() {
    final at = _input('field_code').evaluate();
    return at.isNotEmpty &&
        (at.first.widget as EditableText).focusNode.hasFocus;
  }

  final from = _since.elapsedMilliseconds;
  while (!taken() && _since.elapsedMilliseconds - from < 5000) {
    await _wait(50);
  }
  if (!taken()) {
    await _say('NOTE the boxes of the code did not take the focus');
    await _press('field_code');
    await _wait(900);
  }
  await _type(code);
}

Future<void> _hideKeyboard() async {
  if (Platform.isAndroid) {
    if (await _hand('keyboard') == 'shown') await _hand('back');
  } else {
    FocusManager.instance.primaryFocus?.unfocus();
  }
  await _wait(900);
}

/// The email that the server would send.
Future<String> _codeOf(String kind) async {
  final answer = await http.post(
    Uri.parse('$_server/admin/auth'),
    body: jsonEncode({
      'code': {'email': _email, 'kind': kind},
    }),
  );
  return (jsonDecode(answer.body) as Map)['code'] as String;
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

Future<void> _until(bool Function() it, String what, [int seconds = 9]) async {
  // The simulator draws with no graphics card.
  if (Platform.isIOS)
    seconds *= const int.fromEnvironment('CHECK_SLOW', defaultValue: 3);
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

/// The simulator of iOS stops answering when its screen is asked for, so there
/// the app draws itself. The keyboard and the bar of the system are not in it.
Future<void> _picture(String name) async {
  if (!Platform.isIOS && !Platform.environment.containsKey('CHECK_SELF')) {
    await _ask('picture', name);
    return;
  }
  final view = WidgetsBinding.instance.renderViews.first;
  // ignore: invalid_use_of_protected_member
  final layer = view.layer! as OffsetLayer;
  final image = await layer.toImage(Offset.zero & (view.size * _ownRatio));
  final bytes = await image.toByteData(format: ImageByteFormat.png);
  image.dispose();
  final answer = await http
      .post(
        Uri.parse('$_control/image/$_device/$name'),
        body: bytes!.buffer.asUint8List(),
      )
      .timeout(const Duration(seconds: 60));
  _expect(answer.statusCode == 200, 'a picture is kept');
}

double get _ownRatio =>
    _c.binding.platformDispatcher.views.first.devicePixelRatio;
Future<void> _say(String what) => _ask('say', what);
