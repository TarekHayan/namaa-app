import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/namaa_database.dart';
import 'package:namaa/app/namaa_localizations.dart';
import 'package:namaa/app/namaa_voice.dart';
import 'package:namaa/app/theme/namaa_theme.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft.dart';
import 'package:namaa/core/onboarding/logic/onboarding_draft_store.dart';
import 'package:namaa/core/onboarding/onboarding_page.dart';
import 'package:namaa/core/onboarding/stretch_word.dart';
import 'package:namaa/foundation/account/about_user.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/account/account_state.dart';
import 'package:namaa/foundation/account/open_account.dart';
import 'package:namaa/foundation/first_of.dart';
import 'package:namaa/foundation/settings/device_settings.dart';
import 'package:namaa/foundation/settings/device_settings_cubit.dart';
import 'package:namaa/foundation/sync/sync_schema.dart';

import '../../support/app_host.dart';
import '../../support/namaa_host.dart';

export '../../support/namaa_host.dart' show desktop, mobile;

const _accountId = '6f9c2a52-6d0e-4a57-9c55-9a3b1d1f0c11';

/// The page of onboarding over a real database that stays in memory.
class OnboardingHost {
  OnboardingHost(this.tester, this.account, this.db, this.who);

  final WidgetTester tester;
  final OpenAccount account;
  final NamaaDatabase db;
  final TestAccount who;

  Future<OnboardingDraft?> kept() => OnboardingDraftStore(account).read();

  /// What the account has saved.
  Future<AboutUser> about() => firstOf(account.settings.about);

  /// The app opens to the account, as the real one says once it has its
  /// answers.
  Future<void> opens() async {
    who.now(SignedIn(account));
    await tester.pump();
  }

  late final Widget app;

  /// The app is closed and opened again, on the same account.
  Future<void> reopen() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(app);
    await rest();
  }

  /// Through the ending of a saving.
  Future<void> greeted() async {
    await rest();
    await tester.pump(const Duration(seconds: 1));
  }

  /// The word of the first name, or of the family name.
  StretchController word(int index) => tester
      .widgetList<StretchWord>(find.byType(StretchWord))
      .elementAt(index)
      .controller;

  TextEditingController text(String field) => tester
      .widget<EditableText>(
        find.descendant(
          of: find.byKey(Key('field_$field')),
          matching: find.byType(EditableText),
        ),
      )
      .controller;

  bool focused(String field) => tester
      .widget<EditableText>(
        find.descendant(
          of: find.byKey(Key('field_$field')),
          matching: find.byType(EditableText),
        ),
      )
      .focusNode
      .hasFocus;

  Future<void> write(String field, String text) async {
    await tester.enterText(find.byKey(Key('field_$field')), text);
    await tester.pump();
  }

  /// To the first step: the opening takes a key once it has begun.
  Future<void> passOpening() async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
  }

  /// Lets everything come to rest. The cursor blinks on its own clock.
  Future<void> rest() async {
    await tester.pump();
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> close() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }
}

/// Opens the page on a device of [platform].
Future<OnboardingHost> pumpOnboarding(
  WidgetTester tester, {
  TargetPlatform platform = mobile,
  String language = 'ar',
  Brightness brightness = Brightness.light,
  Size? size,
  double textScale = 1,
  bool still = false,
  String? googleName,
  OnboardingDraft? draft,
  EdgeInsets keyboard = EdgeInsets.zero,
  bool rest = true,
  AboutUser? saved,
  double ratio = 1,
  DateTime? today,
  VoidCallback? onDone,
  bool open = false,
  // Without a kept draft the page begins with the opening, which is passed
  // unless it is what is asked for.
  bool opening = false,
}) async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  tester.view
    ..physicalSize =
        (size ??
            (platform == mobile
                ? const Size(390, 844)
                : const Size(1280, 720))) *
        ratio
    ..devicePixelRatio = ratio
    ..viewInsets = FakeViewPadding(bottom: keyboard.bottom * ratio);
  addTearDown(tester.view.reset);

  final db = NamaaDatabase(
    NativeDatabase.memory(setup: (raw) => addAccountFunctions(raw, _accountId)),
  );
  final account = OpenAccount(id: _accountId, db: db, sync: FakeSync());
  if (draft != null) await OnboardingDraftStore(account).write(draft);
  if (saved != null) await account.settings.saveAbout(saved);
  final settings = testSettings(DeviceSettings(language: language));
  final who = TestAccount(open ? SignedIn(account) : Onboarding(account))
    ..settings = settings;
  final voice = NamaaVoice(who);
  addTearDown(() async {
    await voice.close();
    await who.close();
    await db.close();
  });

  final host = OnboardingHost(tester, account, db, who);
  await tester.pumpWidget(
    host.app = MultiBlocProvider(
      providers: [
        BlocProvider<DeviceSettingsCubit>.value(value: settings),
        BlocProvider<AccountCubit>.value(value: who),
        BlocProvider<NamaaVoice>.value(value: voice),
      ],
      child: BlocBuilder<DeviceSettingsCubit, DeviceSettings>(
        builder: (context, saved) => BlocBuilder<NamaaVoice, Gender?>(
          builder: (context, gender) => MaterialApp(
            debugShowCheckedModeBanner: false,
            themeAnimationStyle: AnimationStyle.noAnimation,
            theme: namaaTheme(brightness).copyWith(platform: platform),
            locale: Locale(saved.language ?? language),
            supportedLocales: namaaLocales,
            localizationsDelegates: namaaLocalizationsFor(gender),
            builder: (context, app) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(textScale),
                disableAnimations: still,
              ),
              child: app!,
            ),
            home: OnboardingPage(
              account: account,
              googleName: googleName,
              onDone: onDone,
              clock: () => today ?? DateTime(2027, 1, 1),
            ),
          ),
        ),
      ),
    ),
  );
  if (!opening && draft == null) await host.passOpening();
  if (rest) await host.rest();
  return host;
}
