import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/core/sign_in/logic/sign_in_cubit.dart';
import 'package:namaa/core/sign_in/logic/sign_in_state.dart';
import 'package:namaa/foundation/account/sent_codes.dart';
import 'package:namaa/foundation/account/sign_in_problem.dart';
import 'package:uuid/uuid.dart';

import '../../support/account_device.dart';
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

    test('another one is told, until it has been read', () async {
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
      cubit.resentSeen();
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

      final other = SignInCubit(account, signIn: true)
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
      final asleep = SignInCubit(account, signIn: true);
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
      cubit = SignInCubit(account, signIn: true);
      write('nour@mail.com', 'old password');
      cubit.moveTo(SignInScreen.forgot);
    });

    Future<void> toNewPassword() async {
      await cubit.sendRecovery();
      await cubit.check('123456');
      cubit.askNewPassword();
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
      cubit.askNewPassword();
      expect(state().screen, SignInScreen.newPassword);
      expect(state().accepted, isFalse);
    });

    test('the plant is thirsty until the new password is complete', () async {
      expect(state().thirst, 1);
      await cubit.sendRecovery();
      expect(state().thirst, 0.72);
      await cubit.check('123456');
      cubit.askNewPassword();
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
