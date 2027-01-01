import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/foundation/account/about_user.dart';
import 'package:uuid/uuid.dart';

import '../../support/account_device.dart';
import '../../support/test_server.dart';

const _sara = AboutUser(
  firstName: 'Sara',
  familyName: 'Ali',
  gender: Gender.female,
  birthDate: BirthDate(1998, 2, 3),
);

void main() {
  late LocalServer server;

  setUpAll(() async => server = await LocalServer.start());
  tearDownAll(() => server.stop());

  test('done is the names and the gender, the birth date may be left out', () {
    expect(const AboutUser().onboarded, isFalse);
    expect(
      const AboutUser(
        firstName: 'S',
        familyName: 'A',
        gender: Gender.male,
      ).onboarded,
      isTrue,
    );
    expect(
      const AboutUser(firstName: 'S', gender: Gender.male).onboarded,
      isFalse,
    );
  });

  test('a birth date is a day written as YYYY-MM-DD', () {
    expect('${const BirthDate(998, 2, 3)}', '0998-02-03');
    expect(BirthDate.tryParse('2000-02-29'), const BirthDate(2000, 2, 29));
    for (final text in ['1900-02-29', '2000-13-01', '2000-1-1', 'x', null]) {
      expect(BirthDate.tryParse(text), isNull, reason: text);
    }
  });

  group('on a device', () {
    late AccountDevice device;
    late String account;

    setUp(() async {
      account = await server.account();
      device = AccountDevice(server);
      await device.start();
      expect(await device.signIn(account), isNull);
    });

    String id(String name) => const Uuid().v5(account, 'setting:$name');
    Future<AboutUser> about() => device.opened.settings.about.first;
    Future<void> save(AboutUser about) =>
        device.opened.settings.saveAbout(about);
    Future<Map<String, String?>> stored() async => {
      for (final row in await device.db.select(device.db.accountSettings).get())
        row.id: row.value,
    };
    Future<void> put(String name, String value) => device.db.customStatement(
      'insert into account_settings (id, value) values (?, ?) '
      'on conflict (id) do update set value = excluded.value',
      [id(name), value],
    );

    test('the answers are saved and heard together', () async {
      final heard = <AboutUser>[];
      final listening = device.opened.settings.about.listen(heard.add);
      await pumpEventQueue();
      await save(_sara);
      await pumpEventQueue(times: 100);
      await listening.cancel();

      expect(heard, [const AboutUser(), _sara]);
      expect((await stored()).keys, {
        id('first_name'),
        id('family_name'),
        id('gender'),
        id('birth_date'),
      });
      expect((await stored())[id('birth_date')], '1998-02-03');
    });

    test('no row for a birth date that was never given', () async {
      await save(
        const AboutUser(
          firstName: 'Sara',
          familyName: 'Ali',
          gender: Gender.female,
        ),
      );
      expect(await stored(), hasLength(3));
    });

    test('only what changes is written', () async {
      await save(_sara);
      await device.db.delete(device.db.outbox).go();
      await save(
        const AboutUser(
          firstName: 'Sarah',
          familyName: 'Ali',
          gender: Gender.female,
          birthDate: BirthDate(1998, 2, 3),
        ),
      );
      final sent = await device.db.select(device.db.outbox).get();
      expect([for (final row in sent) row.id], [id('first_name')]);
    });

    test('an empty birth date takes back a saved one', () async {
      await save(_sara);
      await save(
        const AboutUser(
          firstName: 'Sara',
          familyName: 'Ali',
          gender: Gender.female,
        ),
      );
      expect((await about()).birthDate, isNull);
      expect((await stored())[id('birth_date')], isNull);
    });

    test('what cannot be read is missing, and is not wiped', () async {
      await put('first_name', '  ');
      await put('gender', 'other');
      await put('birth_date', 'the third of May');
      expect(await about(), const AboutUser());

      await save(const AboutUser(familyName: 'Ali'));
      expect((await stored())[id('gender')], 'other');
      expect((await stored())[id('birth_date')], 'the third of May');

      await save(_sara);
      expect(await about(), _sara);
    });
  });

  test('the answers reach a second device', () async {
    final account = await server.account();
    final device = AccountDevice(server);
    await device.start();
    expect(await device.signIn(account), isNull);
    await device.opened.settings.saveAbout(_sara);
    await device.opened.sync.tryNow();
    await _sent(device);

    final other = AccountDevice(server);
    await device.close();
    await other.start();
    expect(await other.signIn(account), isNull);
    expect(await other.opened.settings.about.first, _sara);
  });

  test('two devices that finished offline merge answer by answer', () async {
    final account = await server.account();
    // One session at a time, so the devices take turns.
    final first = AccountDevice(server), second = AccountDevice(server);
    Future<void> offline(AccountDevice device, AboutUser about) async {
      await device.start();
      expect(await device.signIn(account), isNull);
      device.line.cut = true;
      await device.opened.settings.saveAbout(about);
      await device.close();
    }

    await offline(first, _sara);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await offline(
      second,
      const AboutUser(
        firstName: 'Mona',
        familyName: 'Ali',
        gender: Gender.female,
      ),
    );
    Future<void> send(AccountDevice device) async {
      await device.start();
      await device.ready();
      await device.opened.sync.tryNow();
      await _sent(device);
    }

    // The later edit is sent first, and still wins.
    await send(second);
    await second.close();
    await send(first);

    const merged = AboutUser(
      firstName: 'Mona',
      familyName: 'Ali',
      gender: Gender.female,
      birthDate: BirthDate(1998, 2, 3),
    );
    expect(await first.opened.settings.about.first, merged);
  });

  test('the name that Google gives reaches the session', () async {
    final device = AccountDevice(server);
    await device.start();
    Future<String?> signedInAs({String? fullName, String? name}) async {
      final email = '${await server.account()}@gmail.com';
      device.window = () async =>
          SigningIn.googleToken(email, fullName: fullName, name: name);
      await device.account.signInWithGoogleInWindow();
      await device.ready();
      final said = device.session.fullName;
      await device.account.signOut();
      return said;
    }

    expect(await signedInAs(fullName: 'Nour Hassan', name: 'N'), 'Nour Hassan');
    expect(await signedInAs(fullName: ' ', name: 'Nour'), 'Nour');
    expect(await signedInAs(), isNull);
  });
}

/// Waits until nothing is left to send.
Future<void> _sent(AccountDevice device) => device.db
    .select(device.db.outbox)
    .watch()
    .firstWhere((rows) => rows.isEmpty)
    .timeout(const Duration(seconds: 20));
