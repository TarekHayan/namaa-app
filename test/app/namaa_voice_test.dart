import 'dart:convert';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/navigation/namaa_router.dart';
import 'package:namaa/app/namaa_localizations.dart';
import 'package:namaa/app/namaa_voice.dart';
import 'package:namaa/foundation/account/about_user.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/settings/device_settings.dart';
import 'package:namaa/l10n/namaa_strings.dart';
import 'package:namaa/l10n/namaa_strings_ar.dart';
import 'package:namaa/l10n/namaa_strings_en.dart';

import '../support/app_host.dart';

final _usual = NamaaStringsAr(), _en = NamaaStringsEn();
final _man = NamaaStringsArMasc(), _woman = NamaaStringsArFemn();

Map<String, dynamic> _arb(String name) =>
    jsonDecode(File('lib/l10n/app_$name.arb').readAsStringSync())
        as Map<String, dynamic>;

/// The names in braces that a sentence takes.
Set<String> _holders(String sentence) => {
  for (final match in RegExp(r'\{(\w+)[,}]').allMatches(sentence)) match[1]!,
};

void main() {
  group('the two sets', () {
    test('hold only sentences of the usual one, with the same holders', () {
      final usual = _arb('ar');
      for (final name in ['ar_Masc', 'ar_Femn']) {
        final set = _arb(name)..remove('@@locale');
        expect(set, isNotEmpty);
        for (final entry in set.entries) {
          final of = usual[entry.key] as String?;
          expect(of, isNotNull, reason: '$name ${entry.key}');
          expect(entry.value, isNot(of), reason: '$name ${entry.key}');
          expect(
            _holders(entry.value as String),
            _holders(of!),
            reason: '$name ${entry.key}',
          );
        }
      }
    });

    test('fall back to the usual words for all others', () {
      for (final set in [_man, _woman]) {
        expect(set.done, _usual.done);
        expect(set.onboardingNameTitle, _usual.onboardingNameTitle);
        expect(set.newItems(2), _usual.newItems(2));
      }
      expect(_man.close, _usual.close);
      expect(_man.signOutTitle, _usual.signOutTitle);
    });

    test('speak to a man and to a woman', () {
      expect(_usual.onboardingMainButton, 'نكمّل');
      expect(_man.onboardingMainButton, 'كمّل');
      expect(_woman.onboardingMainButton, 'كمّلي');
      expect(_woman.close, 'اقفلي');
      expect(_woman.signOutSavesFirst(2), contains('تخرجي'));
      expect(_woman.signOutOffline(3), startsWith('فيه 3 حاجات'));
    });
  });

  group('the voice', () {
    test('follows the saved gender of the open account only', () async {
      final account = SomeAccount();
      final accounts = TestAccount(GettingReady(account));
      final voice = NamaaVoice(accounts);
      account.settings.says(const AboutUser(gender: Gender.female));
      await pumpEventQueue();
      expect(voice.state, isNull);
      expect(account.settings.heard, isFalse);

      accounts.now(SignedIn(account));
      await pumpEventQueue();
      expect(voice.state, Gender.female);

      accounts.now(const SignedOut(usedBefore: true));
      await pumpEventQueue();
      expect(voice.state, isNull);
      expect(account.settings.heard, isFalse);
      await voice.close();
    });

    test('starts from what was read with the account', () async {
      final account = SomeAccount();
      const about = AboutUser(gender: Gender.female);
      account.settings.says(about);
      final accounts = TestAccount(Onboarding(account, about: about));
      final voice = NamaaVoice(accounts);
      expect(voice.state, Gender.female);
      final heard = <Gender?>[];
      voice.stream.listen(heard.add);
      // Nothing changes when the app opens to the account.
      accounts.now(SignedIn(account, about: about));
      await pumpEventQueue();
      expect(voice.state, Gender.female);
      expect(heard, isEmpty);
      await voice.close();
    });

    test('takes a choice while the account is asked', () async {
      final account = SomeAccount();
      final accounts = TestAccount(Onboarding(account));
      final voice = NamaaVoice(accounts)..choose(Gender.female);
      expect(voice.state, Gender.female);
      accounts.now(SignedIn(account));
      await pumpEventQueue();
      expect(voice.state, Gender.female);
      await voice.close();
    });

    test('a choice wins until a saved gender arrives or changes', () async {
      final account = SomeAccount();
      final voice = NamaaVoice(TestAccount(SignedIn(account)))
        ..choose(Gender.female);
      await pumpEventQueue();
      // The account had nothing to say.
      expect(voice.state, Gender.female);
      // Another answer changes, not the gender.
      account.settings.says(const AboutUser(firstName: 'Mona'));
      await pumpEventQueue();
      expect(voice.state, Gender.female);
      account.settings.says(const AboutUser(gender: Gender.male));
      await pumpEventQueue();
      expect(voice.state, Gender.male);
      voice.choose(Gender.female);
      expect(voice.state, Gender.female);
      await voice.close();
      expect(account.settings.heard, isFalse);
    });

    test('a second account inherits nothing', () async {
      final first = SomeAccount(), second = SomeAccount();
      final accounts = TestAccount(SignedIn(first));
      final voice = NamaaVoice(accounts);
      await pumpEventQueue();
      voice.choose(Gender.female);
      accounts.now(const SignedOut(usedBefore: true));
      await pumpEventQueue();
      voice.choose(Gender.female);
      expect(voice.state, isNull);
      accounts.now(SignedIn(second));
      await pumpEventQueue();
      expect(voice.state, isNull);
      expect(first.settings.heard, isFalse);
      await voice.close();
    });
  });

  group('in the running app', () {
    Future<(TestAccount, SomeAccount)> open(
      WidgetTester tester, {
      String language = 'ar',
    }) async {
      final account = SomeAccount();
      final who = TestAccount(SignedIn(account));
      final router = await pumpApp(
        tester,
        account: who,
        settings: testSettings(DeviceSettings(language: language)),
      );
      await finishLaunch(tester);
      expect(placeOf(router), NamaaRoutes.today);
      return (who, account);
    }

    BuildContext page(WidgetTester tester) =>
        tester.element(find.byKey(const Key('placeholder_out')));

    Future<void> says(
      WidgetTester tester,
      SomeAccount account,
      Gender? gender,
    ) async {
      account.settings.says(AboutUser(gender: gender));
      await tester.pump();
      await tester.pump();
    }

    testWidgets('the words change in place, and the locale stays', (
      tester,
    ) async {
      final (who, account) = await open(tester);
      final before = page(tester);
      expect(NamaaStrings.of(before).close, _usual.close);
      await says(tester, account, Gender.female);
      expect(page(tester), same(before));
      expect(NamaaStrings.of(before).close, _woman.close);
      expect(Localizations.localeOf(before), const Locale('ar'));
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).supportedLocales,
        namaaLocales,
      );
      expect(namaaLocales, const [Locale('ar'), Locale('en')]);

      before.read<NamaaVoice>().choose(Gender.male);
      await tester.pump();
      await tester.pump();
      expect(NamaaStrings.of(before).onboardingMainButton, 'كمّل');

      who.now(const SignedOut(usedBefore: true));
      await tester.pump();
      await tester.pump();
      final app = tester.element(find.byType(Navigator).first);
      expect(
        NamaaStrings.of(app).onboardingMainButton,
        _usual.onboardingMainButton,
      );
      await finishLaunch(tester);
    });

    testWidgets('signing out is asked in the feminine', (tester) async {
      final (_, account) = await open(tester);
      await says(tester, account, Gender.female);
      await tester.tap(find.byKey(const Key('placeholder_out')));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.text(_woman.signOutTitle), findsOneWidget);
      expect(find.text(_woman.signOutSaved), findsOneWidget);
      expect(find.text(_woman.signOutButton), findsWidgets);
    });

    testWidgets('English does not change', (tester) async {
      final (_, account) = await open(tester, language: 'en');
      await says(tester, account, Gender.female);
      final strings = NamaaStrings.of(page(tester));
      expect(strings.close, _en.close);
      expect(strings.signOutTitle, _en.signOutTitle);
    });
  });
}
