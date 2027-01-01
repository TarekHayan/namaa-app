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
import 'package:namaa/core/onboarding/logic/birth_date_rule.dart';
import 'package:namaa/core/onboarding/logic/onboarding_cubit.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft.dart';
import 'package:namaa/core/onboarding/onboarding_page.dart';
import 'package:namaa/core/onboarding/stretch_shape.dart';
import 'package:namaa/foundation/account/about_user.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/account_state.dart';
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

/// Nothing of a run before is here.
late final bool _fresh;
String get _email => '$_name@example.com';
const _password = 'first1-secret';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Also waits until the system lets the app reach this computer.
  final all = await _run();
  final [run, language, theme] = all.split(' ');
  // The runs of one language are one person.
  _name = '${const {'still', 'keys'}.contains(run) ? run : 'nour'}-$language-$theme';
  _fresh = run == 'new' || run == 'still' || run == 'keys';
  if (_fresh) await SharedPreferencesAsync().clear();
  _since.reset();
  await app.main();
  await WidgetsBinding.instance.endOfFrame;
  _listen();
  try {
    await _settle(language, theme);
    switch (run) {
      case 'new':
        await _new();
      case 'middle':
        await _middle();
      case 'next':
        await _next();
      case 'still':
        await _still();
      case 'keys':
        await _keys();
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
  final account = dependencies<AccountCubit>().state.runtimeType;
  if (find.byType(OnboardingPage).evaluate().isNotEmpty) {
    final d = _asked.draft;
    return '$account, ${_part()}, names ${d?.firstName} ${d?.familyName}, '
        'gender ${d?.gender}, date ${d?.day}/${d?.month}/${d?.year}, '
        'missing ${_asked.missing}, error ${_asked.dateError}, '
        'save ${_asked.save}, focus ${FocusManager.instance.primaryFocus}';
  }
  if (find.byType(AccountStage).evaluate().isEmpty) return 'no page, $account';
  return '$account, ${_state.screen}, news ${_state.news}';
}

/// What of the steps is on the screen, for the count of the frames.
String _part() {
  if (find.byKey(const Key('greeting')).evaluate().isNotEmpty) return 'greeting';
  if (find.byKey(const Key('opening')).evaluate().isNotEmpty) return 'opening';
  return _asked.draft?.step.name ?? 'reading';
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
    if (find.byType(OnboardingPage).evaluate().isEmpty) return;
    final of = _slow.putIfAbsent(_part(), () => []);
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
        find.byType(OnboardingPage).evaluate().isNotEmpty ||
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

OnboardingState get _asked =>
    (_c
                .widget(find.byType(BlocConsumer<OnboardingCubit, OnboardingState>))
            as BlocConsumer<OnboardingCubit, OnboardingState>)
        .bloc!
        .state;
SignInState get _state =>
    _c.element(find.byType(AccountStage)).read<SignInCubit>().state;
NamaaStrings get _strings =>
    NamaaStrings.of(_c.element(find.byType(Navigator).first));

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

/// A new account: its first sign-in, the opening and the steps as far as the
/// birth date. The app is killed there.
Future<void> _new() async {
  await _start();
  await _at(SignInScreen.create);
  await _wait(1200);
  await _write('field_email', _email);
  await _write('field_password', _password);
  if (_mobile) await _hideKeyboard();
  await _press('main_button');
  await _at(SignInScreen.code);
  await _wait(1000);
  await _typeCode(await _codeOf('signup'));
  await _asks();
  await _opening();
  await _names();
  await _gender();
  await _dateAndBack();
  await _ok('a new account is asked, as far as the birth date');
}

/// The steps come, and not the app.
Future<void> _asks() async {
  await _until(
    () => find.byType(OnboardingPage).evaluate().isNotEmpty,
    'the steps',
    20,
  );
  _expect(
    dependencies<AccountCubit>().state is Onboarding,
    'the account has not said who it is',
  );
}

Future<void> _opening() async {
  await _until(() => _part() == 'opening', 'the opening');
  final from = _since.elapsedMilliseconds;
  await _wait(900);
  await _picture('01-opening');
  await _wait(900);
  await _picture('02-opening-later');
  await _until(() => _part() == 'names', 'the opening ends', 15);
  await _say('the opening took ${_since.elapsedMilliseconds - from} ms');
  await _until(
    () => find.byType(AccountStage).evaluate().isEmpty,
    'the page of the account is gone',
  );
  await _wait(1500);
  await _picture('03-names');
}

/// Written by the keyboard, except where it has no Arabic.
Future<void> _name1(String key, String name, {bool press = true}) async {
  if (press) await _press(key);
  await _until(() => _focused(key), 'the focus in $key');
  await _wait(_mobile ? 900 : 250);
  if (Platform.isAndroid && _language == 'ar') {
    for (final letter in name.characters) {
      _enter((now) => '$now$letter');
      await _wait(120);
    }
  } else {
    await _type(name);
  }
  await _until(() => _text(key) == name, 'typed into $key: ${_text(key)}', 15);
}

bool _focused(String key) {
  final at = _input(key).evaluate();
  return at.isNotEmpty && (at.first.widget as EditableText).focusNode.hasFocus;
}

Future<void> _names() async {
  final arabic = _language == 'ar';
  final first = arabic ? 'نور' : 'Nour', family = arabic ? 'حسن' : 'Hassan';
  // A system that cannot tell the letters of a word apart does not stretch it.
  _expect(StretchShape.measure('نور').stretches, 'an Arabic word stretches');
  // A computer is ready to be written into, and a phone opens no keyboard.
  if (_mobile) {
    _expect(!_focused('field_first'), 'no keyboard by itself');
  } else {
    await _until(() => _focused('field_first'), 'the focus by itself');
  }

  // Not this account? The question, and staying.
  await _press('bottom_line', link: true);
  await _until(() => _shows('sign_out_message'), 'the question of leaving');
  await _wait(1000);
  await _picture('04-not-yours');
  if (_mobile) {
    await _press('sign_out_stay');
  } else {
    await _hand('key esc');
  }
  await _until(() => !_shows('sign_out_message'), 'staying');
  await _wait(700);

  await _press('main_button');
  await _until(() => _asked.missing.length == 2, 'both names are missing');
  await _wait(900);
  await _picture('05-missing');
  await _name1('field_first', first);
  _expect(_asked.missing.length == 1, 'writing takes the message away');
  // A digit does not enter.
  await _type('7');
  await _until(() => _asked.notices.isNotEmpty, 'a digit is refused');
  _expect(_text('field_first') == first, 'the name stays as it was');
  await _wait(500);
  await _picture('06-digit');
  _above(['field_first', 'field_family', 'main_button']);
  await _name1('field_family', family);
  await _wait(900);
  await _picture('07-names-written');
  _expect(
    _asked.draft!.firstName == first && _asked.draft!.familyName == family,
    'both names are kept',
  );
  if (_mobile) {
    await _hideKeyboard();
    await _press('main_button');
  } else {
    await _hand('key enter');
  }
  await _step(OnboardingStep.gender);
  await _ok('the names');
}

/// What the keyboard of a phone leaves room for.
void _above(List<String> keys) {
  final view = MediaQuery.of(_c.element(find.byType(OnboardingPage)));
  final bottom = view.size.height - view.viewInsets.bottom;
  for (final key in keys) {
    final at = find.byKey(Key(key)).evaluate().isEmpty
        ? null
        : _c.getRect(find.byKey(Key(key)).first);
    unawaited(
      _say(
        'with a keyboard of ${view.viewInsets.bottom}: $key ends at '
        '${at?.bottom}, free to $bottom',
      ),
    );
  }
}

Future<void> _step(OnboardingStep step) =>
    _until(() => _asked.draft?.step == step && !_asked.choosing, '$step', 12);

Gender get _mine => _language == 'ar' ? Gender.male : Gender.female;

Future<void> _gender() async {
  await _wait(1600);
  await _picture('10-gender');
  await _press('gender_${_mine.name}');
  await _wait(500);
  await _picture('11-chosen');
  await _step(OnboardingStep.birthDate);
  _expect(_asked.draft!.gender == _mine, 'the gender is kept');
  await _ok('the gender');
}

String _typed(DateBox box) => _asked.draft!.textOf(box);

/// On a phone each digit is a press of its own.
Future<void> _digits(String digits) async {
  if (!_mobile) return _type(digits);
  for (final digit in digits.split('')) {
    await _type(digit);
    await _wait(180);
  }
}

Future<void> _rubOut() async {
  if (!Platform.isIOS) {
    await _hand('key backspace');
    return;
  }
  final before = (_asked.draft!.date, FocusManager.instance.primaryFocus);
  if (await _hand('key backspace') != 'no') {
    for (var i = 0; i < 40; i++) {
      if (before != (_asked.draft!.date, FocusManager.instance.primaryFocus)) {
        return;
      }
      await _wait(100);
    }
  }
  await _say('NOTE no keyboard of the Mac here: the app rubs out itself');
  _enter((now) => now.isEmpty ? now : now.characters.skipLast(1).string);
}

Future<void> _dateAndBack() async {
  await _until(() => _focused('field_day'), 'the day has the focus', 12);
  await _wait(1500);
  await _picture('20-date');
  if (Platform.isAndroid) {
    await _say('the keyboard is ${await _hand('keyboard')}');
  }
  _above(['box_day', 'finish_button']);

  // The day and the month move on by themselves.
  await _digits('31');
  await _until(() => _focused('field_month'), 'on to the month');
  await _digits('02');
  await _until(() => _focused('field_year'), 'on to the year');
  await _until(
    () => _asked.dateError == DateState.noSuchDay,
    'there is no 31 February',
  );
  await _wait(900);
  await _picture('21-no-such-day');
  // Backspace in an empty box goes to the one before.
  await _rubOut();
  await _until(() => _focused('field_month'), 'back to the month');
  await _rubOut();
  await _until(() => _typed(DateBox.month) == '0', 'the 2 is gone');
  _expect(_asked.dateError == null, 'the message, too');
  await _digits('3');
  await _until(() => _focused('field_year'), 'on to the year again');
  await _digits('1998');
  await _until(() => _typed(DateBox.year) == '1998', 'the year');
  await _wait(900);
  await _picture('22-date-written');
  _expect(
    '${_asked.draft!.date}' == '(day: 31, month: 03, year: 1998)',
    'the date: ${_asked.draft!.date}',
  );

  // Back, and the same choice again.
  if (Platform.isAndroid) {
    if (await _hand('keyboard') == 'shown') {
      await _hand('back');
      await _wait(600);
      _expect(
        _asked.draft!.step == OnboardingStep.birthDate,
        'the first back puts the keyboard away',
      );
    }
    await _hand('back');
  } else if (_mobile) {
    await _hideKeyboard();
    await _press('back_button');
  } else {
    await _hand('key esc');
  }
  await _step(OnboardingStep.gender);
  await _wait(1300);
  await _picture('23-gender-again');
  await _press('gender_${_mine.name}');
  await _step(OnboardingStep.birthDate);
  await _wait(1500);
  _expect(_typed(DateBox.year) == '1998', 'the date is still there');
  await _ok('the birth date, and back');
}

/// The app was killed in the last step. It opens there, and ends without the
/// internet.
Future<void> _middle() async {
  await _asks();
  await _until(() => _asked.draft != null, 'what was written is read');
  await _wait(1800);
  _expect(_part() == 'birthDate', 'no opening, and the last step: ${_part()}');
  final draft = _asked.draft!;
  _expect(draft.firstName.isNotEmpty, 'the names are there');
  _expect(draft.gender == _mine, 'the gender is there');
  _expect(
    '${draft.date}' == '(day: 31, month: 03, year: 1998)',
    'the date is there: ${draft.date}',
  );
  await _picture('30-opened-again');
  await _hand('net off');
  if (_mobile) {
    await _hideKeyboard();
    await _wait(600);
    await _picture('31-no-keyboard');
    await _press('finish_button');
  } else {
    await _until(() => _focused('field_year'), 'the year has the focus');
    // The Windows of GitHub leaves the window behind until it is pressed.
    if (Platform.isWindows) {
      await _press('field_year');
      await _wait(400);
    }
    await _hand('key enter');
  }
  await _greeted('32');
  final account = (dependencies<AccountCubit>().state as SignedIn).account;
  await _say('unsent without the internet: ${account.sync.state.unsent}');
  _expect(account.sync.state.unsent > 0, 'the answers wait');
  await _hand('net on');
  await account.sync.tryNow();
  await _until(() => account.sync.state.unsent == 0, 'they are sent', 70);
  await _ok('ended without the internet, and sent when it is back');
}

Future<void> _greeted(String number) async {
  await _until(() => _part() == 'greeting', 'the ending', 12);
  final from = _since.elapsedMilliseconds;
  await _wait(1300);
  await _picture('$number-greeting');
  await _opened();
  await _say('the ending took ${_since.elapsedMilliseconds - from} ms');
  await _picture('$number-app');
}

Future<void> _opened() async {
  await _until(
    () =>
        find.byType(PlaceholderPage).evaluate().isNotEmpty &&
        find.byType(OnboardingPage).evaluate().isEmpty,
    'the app opens',
    20,
  );
  await _wait(1000);
  _expect(
    dependencies<AccountCubit>().state is SignedIn,
    'the account is open',
  );
}

/// The next time it opens the app itself, and another device that the account
/// signs in on is not asked either: everything of it is fetched.
Future<void> _next() async {
  var asked = false;
  final watch = dependencies<AccountCubit>().stream.listen(
    (state) => asked |= state is Onboarding,
  );
  await _opened();
  _expect(!asked, 'the next time nothing is asked');
  await _picture('40-next-start');
  await _press('placeholder_out');
  await _until(() => _shows('sign_out_message'), 'the question');
  await _wait(900);
  await _press('sign_out_yes');
  await _at(SignInScreen.signIn, 15);
  await _wait(1800);
  await _write('field_email', _email);
  await _write('field_password', _password);
  if (_mobile) await _hideKeyboard();
  await _press('main_button');
  await _opened();
  _expect(!asked, 'an account that has answered is not asked on a new device');
  final about =
      (dependencies<AccountCubit>().state as AccountWithData).about;
  await _say(
    'from the server: ${about.firstName} ${about.familyName}, '
    '${about.gender?.name}, ${about.birthDate}',
  );
  _expect(about.onboarded, 'the names and the gender came');
  _expect(about.gender == _mine, 'the same gender');
  _expect('${about.birthDate}' == '1998-03-31', 'the same birth date');
  await _picture('41-new-device');
  await watch.cancel();
  await _ok('asked once only');
}

/// With less motion, and no birth date.
Future<void> _still() async {
  final context = _c.element(find.byType(Navigator).first);
  _expect(MediaQuery.disableAnimationsOf(context), 'motion is reduced');
  await _start();
  await _at(SignInScreen.create);
  await _wait(600);
  await _write('field_email', _email);
  await _write('field_password', _password);
  if (_mobile) await _hideKeyboard();
  await _press('main_button');
  await _at(SignInScreen.code);
  await _typeCode(await _codeOf('signup'));
  await _asks();
  await _wait(300);
  await _picture('60-still-opening');
  await _until(() => _part() == 'names', 'the opening ends', 15);
  await _wait(400);
  await _picture('61-still-names');
  await _name1('field_first', _language == 'ar' ? 'منى' : 'Mona');
  await _name1('field_family', _language == 'ar' ? 'علي' : 'Ali');
  if (_mobile) await _hideKeyboard();
  await _press('main_button');
  await _step(OnboardingStep.gender);
  await _wait(400);
  await _picture('62-still-gender');
  await _press('gender_female');
  await _step(OnboardingStep.birthDate);
  await _wait(600);
  await _picture('63-still-date');
  if (_mobile) await _hideKeyboard();
  await _press('finish_button');
  await _greeted('64');
  await _ok('with less motion, and no birth date');
}

/// What reaches the names from a keyboard, key by key.
Future<void> _keys() async {
  await _start();
  await _at(SignInScreen.create);
  await _wait(600);
  await _write('field_email', _email);
  await _write('field_password', _password);
  await _hideKeyboard();
  await _press('main_button');
  await _at(SignInScreen.code);
  await _typeCode(await _codeOf('signup'));
  await _asks();
  await _until(() => _part() == 'names', 'the opening ends', 15);
  await _wait(1500);
  EditableTextState at(String key) =>
      (_input(key).evaluate().first as StatefulElement).state
          as EditableTextState;
  Future<void> tell(String what) async {
    await _wait(1500);
    final value = at('field_first').textEditingValue;
    await _say(
      '$what: first "${value.text}" ${value.selection.baseOffset} '
      'composing ${value.composing.start}-${value.composing.end}, '
      'family "${_text('field_family')}", focus ${_focused('field_first')}/'
      '${_focused('field_family')}, draft "${_asked.draft!.firstName}"',
    );
  }

  await _press('field_first');
  await tell('pressed');
  await _picture('90-keyboard');
  final size = MediaQuery.sizeOf(_c.element(find.byType(OnboardingPage)));
  final up = MediaQuery.viewInsetsOf(
    _c.element(find.byType(OnboardingPage)),
  ).bottom;
  await _say('a page of ${size.width} x ${size.height}, a keyboard of $up');
  // The places of q, e, t and i.
  for (final x in [.055, .247, .44, .745]) {
    await _tap(Offset(size.width * x, size.height * .87));
    await tell('a key pressed at $x');
  }
  await _picture('91-after-keys');
  await _hand('type abc');
  await tell('typed abc');
  await _hand('key n');
  await tell('the key n');
  await _say(await _hand('state'));
  await _press('field_family');
  await tell('on to the family name');
  await _hand('type xyz');
  await tell('typed xyz');
  await _picture('92-end');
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
  for (final letter in text.characters) {
    _enter((now) => '$now$letter');
    await _wait(120);
  }
}

/// What the keyboard of a phone tells the field that has the focus.
void _enter(String Function(String now) change) {
  EditableTextState? it;
  FocusManager.instance.primaryFocus!.context!.visitAncestorElements((e) {
    if (e case StatefulElement(state: final EditableTextState state)) {
      it = state;
    }
    return it == null;
  });
  final now = change(it!.textEditingValue.text);
  it!.userUpdateTextEditingValue(
    TextEditingValue(
      text: now,
      selection: TextSelection.collapsed(offset: now.length),
    ),
    SelectionChangedCause.keyboard,
  );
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
