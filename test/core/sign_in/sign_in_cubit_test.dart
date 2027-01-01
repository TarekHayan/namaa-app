import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Color, FontWeight;
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/core/sign_in/logic/sign_in_cubit.dart';
import 'package:namaa/core/sign_in/logic/sign_in_state.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/account/browser_return.dart';
import 'package:namaa/foundation/account/sent_codes.dart';
import 'package:namaa/foundation/account/sign_in_problem.dart';
import 'package:uuid/uuid.dart';

import '../../support/account_device.dart';
import '../../support/app_host.dart';
import '../../support/test_server.dart';
import 'sign_in_host.dart';

/// Answers each try to make an account as the test says.
class _Account extends FakeAccount {
  final made = <(String, String)>[];

  @override
  Future<SignInProblem?> createAccount({
    required String email,
    required String password,
  }) {
    made.add((email, password));
    return super.createAccount(email: email, password: password);
  }
}

void main() {
  late _Account account;
  late SignInCubit cubit;

  setUp(() {
    account = _Account();
    cubit = SignInCubit(account);
  });
  tearDown(() async {
    await cubit.close();
    await account.close();
  });

  SignInState state() => cubit.state;

  void write([String email = 'sara@mail.com', String password = '123456#8']) {
    cubit
      ..emailChanged(email)
      ..passwordChanged(password);
  }

  test('an email has a name, a domain and an ending of two', () {
    for (final good in ['a@b.co', '  sara@mail.com  ', 'ا@ب.مصر']) {
      expect(SignInState.isEmail(good), isTrue, reason: good);
    }
    for (final bad in ['', 'sara', 'a@b', 'a@b.c', 'a b@c.de', 'a@@b.co']) {
      expect(SignInState.isEmail(bad), isFalse, reason: bad);
    }
  });

  test('nothing is said while typing, or on leaving an empty field', () {
    write('sara', '123');
    expect(state().emailProblem, isNull);
    expect(state().passwordProblem, isNull);
    write('', '');
    cubit
      ..leaveEmail()
      ..leavePassword();
    expect(state().emailProblem, isNull);
    expect(state().passwordProblem, isNull);
  });

  test('leaving a wrong field says it, until it is right', () {
    write('sara', '123');
    cubit
      ..leaveEmail()
      ..leavePassword();
    expect(state().emailProblem, EmailProblem.malformed);
    expect(state().passwordProblem, PasswordProblem.incomplete);
    expect(state().refusals, 0);

    // Each time something else is missing.
    for (final password in ['12345#7', '12345678', 'password#']) {
      write('sara@', password);
      expect(state().emailProblem, EmailProblem.malformed);
      expect(state().passwordProblem, PasswordProblem.incomplete);
    }

    write();
    expect(state().emailProblem, isNull);
    expect(state().passwordProblem, isNull);
  });

  test('the button checks both and sends the focus to the first', () async {
    await cubit.create();
    expect(state().emailProblem, EmailProblem.malformed);
    expect(state().passwordProblem, PasswordProblem.incomplete);
    expect(state().focus, SignInField.email);
    expect(state().refusals, 1);

    cubit.emailChanged('sara@mail.com');
    await cubit.create();
    expect(state().focus, SignInField.password);
    expect(state().refusals, 2);
    expect(account.made, isEmpty);
  });

  test('it is busy once, trims the email and goes on to the code', () async {
    account.hold = Completer();
    write(' sara@mail.com ', ' 12345#7');
    final first = cubit.create();
    await cubit.create();
    expect(state().busy, isTrue);
    account.hold!.complete();
    await first;
    expect(account.made, [('sara@mail.com', ' 12345#7')]);
    expect(state().busy, isFalse);
    expect(state().screen, SignInScreen.code);
    expect(state().email, ' sara@mail.com ');
  });

  test('each answer of the server has its place', () async {
    const none = (null, null, null, null);
    for (final (problem, shown) in [
      (
        SignInProblem.emailTaken,
        (EmailProblem.taken, null, null, SignInField.email),
      ),
      (
        SignInProblem.emailInvalid,
        (EmailProblem.malformed, null, null, SignInField.email),
      ),
      (
        SignInProblem.leakedPassword,
        (null, PasswordProblem.leaked, null, SignInField.password),
      ),
      (
        SignInProblem.longPassword,
        (null, PasswordProblem.long, null, SignInField.password),
      ),
      (
        SignInProblem.weakPassword,
        // What the rules here ask for is there, so nothing can be shown.
        (null, null, SignInNews.unexpected, null),
      ),
      (SignInProblem.offline, (null, null, SignInNews.offline, null)),
      (SignInProblem.tooMany, (null, null, SignInNews.tooMany, null)),
      (SignInProblem.unexpected, (null, null, SignInNews.unexpected, null)),
      (SignInProblem.wrong, (null, null, SignInNews.unexpected, null)),
    ]) {
      account.answer = problem;
      write();
      final before = state().refusals;
      await cubit.create();
      final s = state();
      expect(
        (s.emailProblem, s.passwordProblem, s.news, s.focus),
        shown,
        reason: problem.name,
      );
      expect(shown, isNot(none));
      expect(s.refusals, before + 1, reason: problem.name);
      expect(s.busy, isFalse);
      expect(s.screen, SignInScreen.create);
      expect(s.email, 'sara@mail.com');
      expect(s.letters, 8);
      write('', '');
    }
  });

  test('taken and leaked go with the first change of their field', () async {
    write();
    account.answer = SignInProblem.emailTaken;
    await cubit.create();
    cubit.passwordChanged('1234567#9');
    expect(state().emailProblem, EmailProblem.taken);
    cubit.leaveEmail();
    expect(state().emailProblem, EmailProblem.taken);
    cubit.emailChanged('sara@mail.co');
    expect(state().emailProblem, isNull);

    account.answer = SignInProblem.leakedPassword;
    await cubit.create();
    cubit.passwordChanged('12345');
    expect(state().passwordProblem, isNull);
  });

  test('news goes with any change of any field', () async {
    account.answer = SignInProblem.offline;
    write();
    await cubit.create();
    cubit.emailChanged('sara@mail.co');
    expect(state().news, isNull);
    await cubit.create();
    cubit.passwordChanged('123456789');
    expect(state().news, isNull);
  });

  test('the plant comes out with what is written', () async {
    expect(state().growth, closeTo(0.26, 1e-9));
    cubit.emailChanged(' sara ');
    expect(state().growth, closeTo(0.26 + 0.74 * (4 / 16) / 2, 1e-9));
    cubit.emailChanged('a-very-long-name-without-a-domain');
    expect(state().growth, closeTo(0.26 + 0.74 * 0.8 / 2, 1e-9));
    // Half of the password is its length, and a quarter each the number and
    // the symbol.
    for (final (password, share) in [
      ('nama', 0.25),
      ('nam4', 0.5),
      ('na#4', 0.75),
      ('123456789', 0.75),
    ]) {
      write('sara@mail.com', password);
      expect(state().growth, closeTo(0.26 + 0.74 * (1 + share) / 2, 1e-9));
    }
    write('sara@mail.com', '12345678#');
    expect(state().growth, closeTo(1, 1e-9));

    account.answer = SignInProblem.leakedPassword;
    await cubit.create();
    // The plant keeps what it grew.
    expect(state().growth, closeTo(1, 1e-9));
    cubit.passwordChanged('12345678#0');
    expect(state().growth, closeTo(1, 1e-9));
  });

  test('a letter is what a person sees, and no state holds the password', () {
    cubit.passwordChanged('👨‍👩‍👧é secret');
    expect(state().letters, 9);
    expect('${state()}', isNot(contains('secret')));
  });

  group('the code', () {
    Future<void> toCode() async {
      write(' sara@mail.com ', 'a secret password 1!');
      await cubit.create();
    }

    test('comes after the account, with the plant whole', () async {
      await toCode();
      expect(state().screen, SignInScreen.code);
      expect(state().message, CodeMessage.none);
      cubit.back();
      write('sara@mail.com', '1234');
      expect(state().growth, lessThan(1));
    });

    test('going back keeps what was written', () async {
      await toCode();
      expect(state().growth, 1);
      cubit.back();
      expect(state().screen, SignInScreen.create);
      expect(state().email, ' sara@mail.com ');
      expect(state().letters, 20);
    });

    test('is checked once it has six digits, with what was written', () async {
      await toCode();
      await cubit.check('12345');
      expect(account.confirmed, isEmpty);
      account.codeHold = Completer();
      final first = cubit.check('123456');
      await cubit.check('123456');
      expect(state().message, CodeMessage.checking);
      expect(state().codeHeld, isTrue);
      cubit
        ..back()
        ..codeTyped();
      expect(state().screen, SignInScreen.code);
      expect(state().message, CodeMessage.checking);
      account.codeHold!.complete();
      await first;
      expect(account.confirmed, [
        ('sara@mail.com', '123456', 'a secret password 1!'),
      ]);
      expect(state().accepted, isTrue);
      expect(state().message, CodeMessage.none);
      cubit.back();
      await cubit.check('654321');
      expect(state().screen, SignInScreen.code);
      expect(account.confirmed, hasLength(1));
    });

    test('each answer has its place, and typing clears it', () async {
      await toCode();
      for (final (problem, message, news) in [
        (SignInProblem.wrongCode, CodeMessage.wrong, null),
        (SignInProblem.oldCode, CodeMessage.expired, null),
        (SignInProblem.offline, CodeMessage.none, SignInNews.offline),
        (SignInProblem.tooMany, CodeMessage.none, SignInNews.tooMany),
        (SignInProblem.wrong, CodeMessage.none, SignInNews.unexpected),
      ]) {
        account.codeAnswer = problem;
        final before = state().refusals;
        await cubit.check('123456');
        expect((state().message, state().news), (message, news));
        expect(state().refusals, before + 1);
        expect(state().focus, isNull);
        cubit.codeTyped();
        expect(
          (state().message, state().news),
          (CodeMessage.none, null),
          reason: problem.name,
        );
      }
    });

    testWidgets('another one is told, until it has been read', (tester) async {
      await toCode();
      account.sendHold = Completer();
      final first = cubit.resend();
      await cubit.resend();
      expect(state().resending, isTrue);
      account.sendHold!.complete();
      await first;
      expect(account.sent, [(CodeKind.confirm, 'sara@mail.com')]);
      expect(state().resending, isFalse);
      expect(state().message, CodeMessage.resent);
      expect(state().resends, 1);
      await tester.pump(NamaaTiming.toast - const Duration(milliseconds: 1));
      expect(state().message, CodeMessage.resent);
      await tester.pump(const Duration(milliseconds: 1));
      expect(state().message, CodeMessage.none);

      account.sendAnswer = SignInProblem.offline;
      await cubit.resend();
      expect(state().news, SignInNews.offline);
      expect(state().resends, 1);
    });

    for (final answer in [null, SignInProblem.offline]) {
      test('a code that is checked is left alone by a send that ends with '
          '${answer?.name ?? 'success'}', () async {
        await toCode();
        account
          ..sendHold = Completer()
          ..codeHold = Completer()
          ..sendAnswer = answer;
        final send = cubit.resend();
        final check = cubit.check('123456');
        final refusals = state().refusals;
        account.sendHold!.complete();
        await send;
        expect(state().resending, isFalse);
        expect(state().message, CodeMessage.checking);
        expect(state().news, isNull);
        expect(state().resends, 0);
        expect(state().refusals, refusals);
        account.codeHold!.complete();
        await check;
      });
    }

    test('no state holds the code or the password', () async {
      await toCode();
      account.codeAnswer = SignInProblem.wrongCode;
      await cubit.check('918273');
      expect('${state()}', isNot(contains('918273')));
      expect('${state()}', isNot(contains('secret')));
    });
  });

  group('signing in', () {
    setUp(() => cubit.moveTo(SignInScreen.signIn));

    test('an empty password is refused, and any other is taken', () async {
      cubit.emailChanged('sara');
      await cubit.signIn();
      expect(state().emailProblem, EmailProblem.malformed);
      expect(state().passwordProblem, PasswordProblem.empty);
      expect(state().focus, SignInField.email);
      expect(account.entered, isEmpty);

      write(' sara@mail.com ', '1');
      expect(state().passwordProblem, isNull);
      await cubit.signIn();
      expect(account.entered, [('sara@mail.com', '1')]);
      expect(state().accepted, isTrue);
      expect(state().busy, isTrue);
    });

    test('leaving says a malformed email only', () {
      write('sara', '123');
      cubit
        ..leaveEmail()
        ..leavePassword();
      expect(state().emailProblem, EmailProblem.malformed);
      expect(state().passwordProblem, isNull);
    });

    test('each answer has its place, and what was written stays', () async {
      for (final (problem, news) in [
        (SignInProblem.wrong, SignInNews.wrong),
        (SignInProblem.offline, SignInNews.offline),
        (SignInProblem.tooMany, SignInNews.tooMany),
        (SignInProblem.unexpected, SignInNews.unexpected),
      ]) {
        account.signInAnswer = problem;
        write();
        final before = state().refusals;
        await cubit.signIn();
        expect(state().news, news);
        expect(state().refusals, before + 1);
        expect(state().busy, isFalse);
        expect(state().letters, 8);
        expect(state().screen, SignInScreen.signIn);
        write('', '');
        expect(state().news, isNull);
      }
    });

    test('a password from before the rules still signs in', () async {
      for (final password in ['abc', '12345678', 'namaa2026']) {
        write('sara@mail.com', password);
        cubit.leavePassword();
        expect(state().passwordProblem, isNull);
        await cubit.signIn();
        expect(state().passwordProblem, isNull, reason: password);
        expect(state().focus, isNot(SignInField.password));
      }
    });

    test('an email never confirmed gets a code, and comes back', () async {
      account.signInAnswer = SignInProblem.notConfirmed;
      write(' sara@mail.com ', 'a secret password 1!');
      await cubit.signIn();
      expect(account.sent, [(CodeKind.confirm, 'sara@mail.com')]);
      expect(state().screen, SignInScreen.code);
      expect(state().flow, CodeFlow.confirm);
      expect(state().busy, isFalse);
      await cubit.check('123456');
      expect(account.confirmed.single.$3, 'a secret password 1!');

      account.now(const SignedOut(usedBefore: true));
      final other = SignInCubit(account)
        ..emailChanged('sara@mail.com')
        ..passwordChanged('1');
      addTearDown(other.close);
      await other.signIn();
      other.back();
      expect(other.state.screen, SignInScreen.signIn);
      expect(other.state.letters, 1);

      account.sendAnswer = SignInProblem.offline;
      await other.signIn();
      expect(other.state.screen, SignInScreen.signIn);
      expect(other.state.news, SignInNews.offline);
      expect(other.state.busy, isFalse);
    });

    test('the email goes to the other screen, the password does not', () async {
      write('sara', 'a secret password 1!');
      await cubit.signIn();
      cubit.moveTo(SignInScreen.create);
      expect(state().email, 'sara');
      expect(state().letters, 0);
      expect(state().metRules, isEmpty);
      expect(state().emailProblem, EmailProblem.malformed);
      expect(state().passwordProblem, isNull);
      expect(state().fromCreate, isFalse);
      cubit.moveTo(SignInScreen.signIn);
      expect(state().fromCreate, isTrue);
      await cubit.signIn();
      expect(state().passwordProblem, PasswordProblem.empty);
      expect('${state()}', isNot(contains('secret')));

      cubit
        ..emailChanged('')
        ..moveTo(SignInScreen.create);
      expect(state().emailProblem, isNull);
    });

    test('the plant is whole', () {
      expect(state().growth, 1);
      expect(state().sleep, 0);
    });

    test('a plant that sleeps wakes with five letters, for good', () {
      account.now(const SignedOut(usedBefore: true));
      final asleep = SignInCubit(account);
      addTearDown(asleep.close);
      expect(asleep.state.sleep, 1);
      asleep
        ..emailChanged('ab')
        ..passwordChanged('1');
      expect(asleep.state.sleep, closeTo(0.4, 1e-9));
      asleep.passwordChanged('123');
      expect(asleep.state.asleep, isFalse);
      asleep
        ..emailChanged('')
        ..passwordChanged('');
      expect(asleep.state.sleep, 0);
    });
  });

  group('a forgotten password', () {
    setUp(() async {
      await cubit.close();
      account.now(const SignedOut(usedBefore: true));
      cubit = SignInCubit(account);
      write('nour@mail.com', 'old password');
      cubit.moveTo(SignInScreen.forgot);
    });

    Future<void> toNewPassword() async {
      await cubit.sendRecovery();
      await cubit.check('123456');
      cubit.settled(still: false);
    }

    test('takes the email along, and not the password', () {
      expect(state().screen, SignInScreen.forgot);
      expect(state().email, 'nour@mail.com');
      expect(state().letters, 0);
      expect(state().emailProblem, isNull);
      cubit
        ..emailChanged('nour')
        ..moveTo(SignInScreen.signIn);
      expect(state().email, 'nour');
      expect(state().emailProblem, EmailProblem.malformed);
    });

    test('keeps where signing in was opened from', () {
      expect(state().fromCreate, isFalse);
      cubit.moveTo(SignInScreen.signIn);
      expect(state().fromCreate, isFalse);
      cubit
        ..moveTo(SignInScreen.create)
        ..moveTo(SignInScreen.signIn)
        ..moveTo(SignInScreen.forgot)
        ..moveTo(SignInScreen.signIn);
      expect(state().fromCreate, isTrue);
    });

    test('a malformed email sends nothing', () async {
      cubit.emailChanged('nour');
      await cubit.sendRecovery();
      expect(state().emailProblem, EmailProblem.malformed);
      expect(state().focus, SignInField.email);
      expect(account.sent, isEmpty);
    });

    test('sends a code of its own kind, once for two presses', () async {
      account.sendHold = Completer();
      final first = cubit.sendRecovery();
      expect(state().busy, isTrue);
      await cubit.sendRecovery();
      account.sendHold!.complete();
      await first;
      expect(account.sent, [(CodeKind.recover, 'nour@mail.com')]);
      expect(state().screen, SignInScreen.code);
      expect(state().flow, CodeFlow.forgot);
      expect(state().codeKind, CodeKind.recover);
    });

    for (final (problem, news) in const [
      (SignInProblem.offline, SignInNews.offline),
      (SignInProblem.tooMany, SignInNews.tooMany),
      (SignInProblem.unexpected, SignInNews.unexpected),
    ]) {
      test('${problem.name} is told about the screen', () async {
        account.sendAnswer = problem;
        await cubit.sendRecovery();
        expect(state().screen, SignInScreen.forgot);
        expect(state().news, news);
        expect(state().busy, isFalse);
      });
    }

    test('another code, and back to the email', () async {
      await cubit.sendRecovery();
      await cubit.resend();
      expect(account.sent.last, (CodeKind.recover, 'nour@mail.com'));
      cubit.back();
      expect(state().screen, SignInScreen.forgot);
      expect(state().email, 'nour@mail.com');
    });

    test('its code is taken, and then comes the new password', () async {
      await cubit.sendRecovery();
      await cubit.check('123456');
      expect(account.recovered, [('nour@mail.com', '123456')]);
      expect(account.confirmed, isEmpty);
      expect(state().accepted, isTrue);
      cubit.settled(still: false);
      expect(state().screen, SignInScreen.newPassword);
      expect(state().accepted, isFalse);
    });

    test('the plant is thirsty until the new password is complete', () async {
      expect(state().thirst, 1);
      await cubit.sendRecovery();
      expect(state().thirst, 0.72);
      await cubit.check('123456');
      cubit.settled(still: false);
      expect(state().thirst, 0.42);
      expect(state().metRules, isEmpty);
      cubit.passwordChanged('nam4');
      expect(state().thirst, closeTo(0.21, 1e-9));
      cubit.passwordChanged('12345678#');
      expect(state().thirst, 0);
      cubit.moveTo(SignInScreen.signIn);
      expect(state().thirst, 0);
    });

    test('an incomplete new password is told, and nothing is asked', () async {
      await toNewPassword();
      cubit
        ..passwordChanged('namaa2026')
        ..leavePassword();
      expect(state().passwordProblem, PasswordProblem.incomplete);
      cubit.passwordChanged('');
      await cubit.choosePassword();
      expect(state().passwordProblem, PasswordProblem.incomplete);
      expect(state().focus, SignInField.password);
      expect(account.chosen, isEmpty);
    });

    test('the new password lets the person in', () async {
      await toNewPassword();
      cubit.passwordChanged('namaa#2026');
      await cubit.choosePassword();
      expect(account.chosen, ['namaa#2026']);
      expect(state().accepted, isTrue);
      expect(state().busy, isTrue);
      expect(state().toString(), isNot(contains('namaa#2026')));
    });

    for (final (problem, told, news) in const [
      (SignInProblem.leakedPassword, PasswordProblem.leaked, null),
      (SignInProblem.longPassword, PasswordProblem.long, null),
      (SignInProblem.weakPassword, null, SignInNews.unexpected),
      (SignInProblem.offline, null, SignInNews.offline),
      (SignInProblem.tooMany, null, SignInNews.tooMany),
      (SignInProblem.unexpected, null, SignInNews.unexpected),
    ]) {
      test('a new password that is ${problem.name} stays there', () async {
        account.chooseAnswer = problem;
        await toNewPassword();
        cubit.passwordChanged('namaa#2026');
        await cubit.choosePassword();
        expect(state().screen, SignInScreen.newPassword);
        expect(state().passwordProblem, told);
        expect(state().news, news);
        expect(state().busy, isFalse);
        expect(state().letters, 10);
      });
    }

    test('a recovery that is gone starts over, with news', () async {
      account.chooseAnswer = SignInProblem.wrongCode;
      await toNewPassword();
      cubit.passwordChanged('namaa#2026');
      await cubit.choosePassword();
      expect(state().screen, SignInScreen.forgot);
      expect(state().news, SignInNews.unexpected);
      expect(state().email, 'nour@mail.com');
      expect(state().letters, 0);
      expect(state().metRules, isEmpty);
      expect(state().busy, isFalse);
    });

    test('giving the new password up leaves the recovery', () async {
      await toNewPassword();
      cubit.moveTo(SignInScreen.signIn);
      expect(account.left, 1);
      expect(state().screen, SignInScreen.signIn);
      expect(state().email, 'nour@mail.com');
    });
  });

  group('getting in', () {
    // The connection is asked about before Google.
    setUpAll(TestWidgetsFlutterBinding.ensureInitialized);

    final open = SignedIn(SomeAccount());
    final arriving = GettingReady(SomeAccount());
    // Its data is here, and it has not said who the user is: it has arrived.
    final asked = Onboarding(SomeAccount());
    const left = SignedOut(usedBefore: true);

    const colors = (
      background: Color(0xFF000000),
      title: Color(0xFF000000),
      text: Color(0xFF000000),
    );
    const font = (size: 14.0, height: 1.2, weight: FontWeight.w400);
    const page = ReturnPage(
      title: '',
      text: '',
      language: 'ar',
      rightToLeft: true,
      light: colors,
      dark: colors,
      titleFont: font,
      textFont: font,
    );

    Future<void> told(AccountState who) async {
      account.now(who);
      await pumpEventQueue();
    }

    void toSignIn() => cubit.moveTo(SignInScreen.signIn);

    Future<void> toForgot() async {
      toSignIn();
      cubit
        ..emailChanged('nour@mail.com')
        ..moveTo(SignInScreen.forgot);
    }

    Future<void> toNewPassword() async {
      await toForgot();
      await cubit.sendRecovery();
      await cubit.check('123456');
      cubit
        ..settled(still: false)
        ..passwordChanged('namaa#2026');
    }

    Future<void> toCode() async {
      write();
      await cubit.create();
    }

    /// Starts a try and leaves it under way. Gives what answers it.
    final tries = <String, Future<Future<void> Function()> Function()>{
      'signing in': () async {
        toSignIn();
        write();
        account.signInHold = Completer();
        final done = cubit.signIn();
        return () {
          account.signInHold!.complete();
          return done;
        };
      },
      'a code': () async {
        await toCode();
        account
          ..codeOpens = null
          ..codeHold = Completer();
        final done = cubit.check('123456');
        return () {
          account.codeHold!.complete();
          return done;
        };
      },
      'a new password': () async {
        await toNewPassword();
        account.chooseHold = Completer();
        final done = cubit.choosePassword();
        return () {
          account.chooseHold!.complete();
          return done;
        };
      },
      'the browser': () async {
        final done = cubit.googleInBrowser(page);
        await pumpEventQueue();
        return () {
          account.google!.complete(const GoogleWorked());
          return done;
        };
      },
      'the window': () async {
        final done = cubit.googleInWindow();
        await pumpEventQueue();
        return () {
          account.window!.complete(const GoogleWorked());
          return done;
        };
      },
    };

    /// Takes a try to where the server has said yes, with the account [who].
    Future<void> accepted(String way, AccountState who) async {
      // A new password makes the account itself.
      if (way == 'a new password') account.chooseOpens = who;
      final answer = await tries[way]!();
      if (way != 'a new password') await told(who);
      await answer();
      await pumpEventQueue();
    }

    (SignInScreen, bool, bool) shown() =>
        (state().screen, state().accepted, state().entered);

    for (final (way, screen) in const [
      ('signing in', SignInScreen.signIn),
      ('a new password', SignInScreen.newPassword),
      ('the browser', SignInScreen.browser),
      ('the window', SignInScreen.create),
    ]) {
      test('$way with the account open is in once settled', () async {
        await accepted(way, open);
        expect(shown(), (screen, true, false));
        cubit.settled(still: false);
        expect(shown(), (screen, true, true));
      });

      test('$way with the data on its way goes to wait by itself', () async {
        final states = <(SignInScreen, bool)>[];
        cubit.stream.listen((s) => states.add((s.screen, s.accepted)));
        await accepted(way, arriving);
        expect(states.sublist(states.length - 2), [
          (screen, true),
          (SignInScreen.ready, false),
        ]);
        expect((state().way, state().arrived), (ReadyWay.signIn, false));
        cubit.settled(still: false);
        expect(shown(), (SignInScreen.ready, false, false));
      });

      test('$way whose account has left goes to signing in', () async {
        await accepted(way, open);
        await told(left);
        expect(shown(), (SignInScreen.signIn, false, false));
        expect(state().departures, 1);
        cubit.settled(still: false);
        expect(shown(), (SignInScreen.signIn, false, false));
      });
    }

    for (final (name, who, still, screen, arrived, entered) in [
      ('open', open, false, SignInScreen.ready, true, false),
      ('open, without motion', open, true, SignInScreen.code, false, true),
      ('to be asked', asked, false, SignInScreen.ready, true, false),
      (
        'to be asked, without motion',
        asked,
        true,
        SignInScreen.code,
        false,
        true,
      ),
      ('getting ready', arriving, false, SignInScreen.ready, false, false),
      (
        'getting ready, without motion',
        arriving,
        true,
        SignInScreen.ready,
        false,
        false,
      ),
      ('left', left, false, SignInScreen.signIn, false, false),
    ]) {
      test('a code waits to be settled, the account $name', () async {
        await accepted('a code', who);
        expect(shown(), (SignInScreen.code, true, false));
        cubit.settled(still: still);
        expect(state().screen, screen);
        expect((state().arrived, state().entered), (arrived, entered));
        if (screen == SignInScreen.ready) expect(state().way, ReadyWay.code);
      });
    }

    for (final (name, who) in [('open', open), ('getting ready', arriving)]) {
      test('a forgotten code leads to the new password, $name', () async {
        await toForgot();
        await cubit.sendRecovery();
        await cubit.check('123456');
        await told(who);
        expect(shown(), (SignInScreen.code, true, false));
        cubit.settled(still: false);
        expect(shown(), (SignInScreen.newPassword, false, false));
      });
    }

    test('a forgotten code whose account has left starts over', () async {
      await toForgot();
      await cubit.sendRecovery();
      await cubit.check('123456');
      await told(left);
      cubit.settled(still: false);
      expect(shown(), (SignInScreen.signIn, false, false));
    });

    test('the data arriving is told while it is waited for', () async {
      await told(arriving);
      expect(state().arrived, isFalse);
      await told(open);
      expect((state().screen, state().arrived), (SignInScreen.ready, true));
      expect(state().entered, isFalse);
      cubit.enter();
      expect(state().entered, isTrue);
    });

    test('the data of an account to be asked arrives as of another', () async {
      await told(arriving);
      await told(asked);
      expect((state().screen, state().arrived), (SignInScreen.ready, true));
      expect(cubit.account, same(asked.account));
    });

    final screens = <String, Future<void> Function()>{
      'creating': () async {},
      'signing in': () async => toSignIn(),
      'forgot': toForgot,
      'the new password': toNewPassword,
      'the code': toCode,
    };
    for (final MapEntry(key: name, value: go) in screens.entries) {
      test('an account opening by another way on $name lets in', () async {
        await go();
        await told(open);
        expect(state().entered, isTrue);
      });

      test('an account to be asked on $name lets in', () async {
        await go();
        await told(asked);
        expect(state().entered, isTrue);
      });

      test('an account getting ready on $name is waited for', () async {
        await go();
        await told(arriving);
        expect(state().screen, SignInScreen.ready);
        expect((state().way, state().entered), (ReadyWay.signIn, false));
      });
    }

    for (final way in tries.keys) {
      test('an account opening while $way is under way is left', () async {
        account.chooseAnswer = SignInProblem.offline;
        await tries[way]!();
        final before = state();
        await told(open);
        await told(arriving);
        expect(state(), before);
      });
    }

    for (final (name, answer) in const [
      ('is closed', GoogleCancelled()),
      ('fails', GoogleFailed(SignInProblem.offline)),
    ]) {
      for (final who in [open, arriving]) {
        test('a window that $name looks again, $who', () async {
          final done = cubit.googleInWindow();
          await pumpEventQueue();
          await told(who);
          account.window!.complete(answer);
          await done;
          if (who == open) {
            expect(state().entered, isTrue);
          } else {
            expect(state().screen, SignInScreen.ready);
          }
        });
      }
    }

    for (final stays in [true, false]) {
      test('an open question holds, and then who '
          '${stays ? 'stays' : 'left'}', () async {
        await accepted('signing in', open);
        cubit
          ..questionOpened()
          ..settled(still: false);
        expect(state().entered, isFalse);
        cubit.questionClosed(left: !stays);
        expect(state().entered, stays);
      });
    }

    test('nothing enters when the account leaves under a question', () async {
      await told(arriving);
      await told(open);
      cubit
        ..questionOpened()
        ..enter();
      await told(left);
      cubit.questionClosed(left: false);
      expect(shown(), (SignInScreen.signIn, false, false));
    });

    test('the password of an account that left is forgotten', () async {
      await accepted('signing in', open);
      await told(left);
      cubit.emailChanged('sara@mail.com');
      await cubit.signIn();
      expect(state().passwordProblem, PasswordProblem.empty);
      expect(account.entered, hasLength(1));
    });

    test('after getting in and leaving, one gets in again', () async {
      await told(arriving);
      await told(open);
      cubit.enter();
      await told(left);
      expect(shown(), (SignInScreen.signIn, false, false));
      await told(arriving);
      await told(open);
      cubit.enter();
      expect(state().entered, isTrue);
    });

    test('also after getting in by another way', () async {
      await told(open);
      expect(state().entered, isTrue);
      await told(left);
      expect((state().entered, state().departures), (false, 0));
      await told(open);
      expect(state().entered, isTrue);
    });

    const server = SignedOut(byServer: true, usedBefore: true);
    for (final (name, who, newHere, screen, asleep, safety, entered) in [
      (
        'opening',
        const AccountOpening(),
        false,
        SignInScreen.create,
        false,
        false,
        false,
      ),
      (
        'opening',
        const AccountOpening(),
        true,
        SignInScreen.create,
        false,
        false,
        false,
      ),
      (
        'failed',
        const AccountFailed(),
        false,
        SignInScreen.create,
        false,
        false,
        false,
      ),
      (
        'failed',
        const AccountFailed(),
        true,
        SignInScreen.create,
        false,
        false,
        false,
      ),
      (
        'a new device',
        const SignedOut(),
        false,
        SignInScreen.create,
        false,
        false,
        false,
      ),
      (
        'a new device',
        const SignedOut(),
        true,
        SignInScreen.create,
        false,
        false,
        false,
      ),
      ('left', left, false, SignInScreen.signIn, true, false, false),
      ('left', left, true, SignInScreen.create, false, false, false),
      (
        'signed out by the server',
        server,
        false,
        SignInScreen.signIn,
        true,
        true,
        false,
      ),
      (
        'signed out by the server',
        server,
        true,
        SignInScreen.signIn,
        true,
        true,
        false,
      ),
      (
        'getting ready',
        arriving,
        false,
        SignInScreen.ready,
        false,
        false,
        false,
      ),
      (
        'getting ready',
        arriving,
        true,
        SignInScreen.ready,
        false,
        false,
        false,
      ),
      ('open', open, false, SignInScreen.signIn, true, false, true),
      ('open', open, true, SignInScreen.create, false, false, true),
    ]) {
      test('begins on ${screen.name}: $name, new here: $newHere', () async {
        await told(who);
        final first = SignInCubit(account, newHere: newHere);
        addTearDown(first.close);
        final s = first.state;
        expect(
          (s.screen, s.asleep, s.safety, s.entered),
          (screen, asleep, safety, entered),
        );
      });
    }
  });

  group('the code on the server', () {
    late LocalServer server;
    late AccountDevice device;

    setUpAll(() async => server = await LocalServer.start());
    tearDownAll(() => server.stop());

    test('a wrong one is told, and the right one opens the account', () async {
      device = AccountDevice(server);
      await device.start();
      final email = 'code-${const Uuid().v4()}@test.invalid';
      final real = SignInCubit(device.account);
      addTearDown(real.close);
      real
        ..emailChanged(email)
        ..passwordChanged('namaa#2026');
      await real.create();
      expect(real.state.screen, SignInScreen.code);
      await real.check('000000');
      expect(real.state.message, CodeMessage.wrong);
      await real.check(await server.latestCode(email, CodeKind.confirm));
      expect(real.state.accepted, isTrue);
      await device.ready();
    });
  });
}
