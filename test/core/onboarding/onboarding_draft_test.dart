import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft_store.dart';
import 'package:namaa/foundation/account/about_user.dart';

import '../../support/account_device.dart';
import '../../support/test_server.dart';

const _about = AboutUser(
  firstName: 'Sara',
  familyName: 'Ali',
  gender: Gender.female,
  birthDate: BirthDate(1998, 12, 3),
);

const _draft = OnboardingDraft(
  step: OnboardingStep.birthDate,
  firstName: 'Sara',
  familyName: 'Ali',
  gender: Gender.female,
  day: '3',
  month: '1',
  year: '19',
);

void main() {
  group('the draft to begin with', () {
    test('is the kept one, also with empty names', () {
      expect(
        firstDraft(
          kept: const OnboardingDraft(),
          saved: _about,
          googleName: 'Nour Hassan',
        ),
        const OnboardingDraft(),
      );
    });

    test('takes the name of Google for empty names on the names step', () {
      expect(
        firstDraft(
          kept: const OnboardingDraft(year: '19'),
          saved: const AboutUser(),
          googleName: 'Nour Hassan',
        ),
        const OnboardingDraft(
          firstName: 'Nour',
          familyName: 'Hassan',
          year: '19',
        ),
      );
      const later = OnboardingDraft(step: OnboardingStep.gender);
      const typed = OnboardingDraft(familyName: 'Ali');
      for (final kept in [later, typed]) {
        expect(
          firstDraft(
            kept: kept,
            saved: const AboutUser(),
            googleName: 'Nour Hassan',
          ),
          kept,
        );
      }
    });

    test('is what the account has saved before the name of Google', () {
      expect(
        firstDraft(saved: _about, googleName: 'Nour Hassan'),
        const OnboardingDraft(
          firstName: 'Sara',
          familyName: 'Ali',
          gender: Gender.female,
          day: '03',
          month: '12',
          year: '1998',
        ),
      );
      expect(
        firstDraft(
          saved: const AboutUser(firstName: 'Sara'),
          googleName: 'Nour Hassan',
        ).familyName,
        '',
      );
    });

    test('or else the name of Google, or else empty', () {
      expect(
        firstDraft(saved: const AboutUser(), googleName: 'nour hassan'),
        const OnboardingDraft(firstName: 'Nour', familyName: 'Hassan'),
      );
      expect(firstDraft(saved: const AboutUser()), const OnboardingDraft());
    });
  });

  group('the kept draft', () {
    late LocalServer server;

    setUpAll(() async => server = await LocalServer.start());
    tearDownAll(() => server.stop());

    test(
      'survives closing the app and signing out, and is never unsent',
      () async {
        final first = await server.account(), second = await server.account();
        final device = AccountDevice(server);
        await device.start();
        expect(await device.signIn(first), isNull);
        OnboardingDraftStore store() => OnboardingDraftStore(device.opened);

        expect(await store().read(), isNull);
        await store().write(const OnboardingDraft(firstName: 'S'));
        await store().write(_draft);
        expect(await store().read(), _draft);
        expect(await device.db.select(device.db.outbox).get(), isEmpty);
        expect(device.opened.sync.state.unsent, 0);

        await device.start();
        await device.ready();
        expect(await store().read(), _draft);

        await device.account.signOut();
        expect(await device.signIn(second), isNull);
        expect(await store().read(), isNull);
        expect(await device.opened.settings.about.first, const AboutUser());

        await device.account.signOut();
        expect(await device.signIn(first), isNull);
        expect(await store().read(), _draft);
      },
    );

    test('finishing saves the answers and forgets it', () async {
      final device = AccountDevice(server);
      await device.start();
      expect(await device.signIn(await server.account()), isNull);
      final store = OnboardingDraftStore(device.opened);
      await store.write(_draft);

      await store.finish(_about);
      expect(await store.read(), isNull);
      expect(await device.opened.settings.about.first, _about);
    });

    test('a finishing that fails keeps both as they were', () async {
      final device = AccountDevice(server);
      await device.start();
      expect(await device.signIn(await server.account()), isNull);
      final store = OnboardingDraftStore(device.opened);
      await store.write(_draft);
      await device.db.customStatement(
        "create trigger stop before delete on onboarding_drafts "
        "begin select raise(abort, 'no'); end",
      );

      await expectLater(store.finish(_about), throwsA(anything));
      expect(await store.read(), _draft);
      expect(await device.opened.settings.about.first, const AboutUser());
    });

    test('can be dropped, and unknown words in it read as none', () async {
      final device = AccountDevice(server);
      await device.start();
      expect(await device.signIn(await server.account()), isNull);
      final store = OnboardingDraftStore(device.opened);
      await store.write(_draft);
      await device.db.customStatement(
        "update onboarding_drafts set step = 'x', gender = 'x'",
      );
      final read = await store.read();
      expect(read!.step, OnboardingStep.names);
      expect(read.gender, isNull);

      await store.drop();
      expect(await store.read(), isNull);
    });
  });
}
