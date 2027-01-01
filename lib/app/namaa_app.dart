import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/app_icon.dart';
import 'package:namaa/app/namaa_localizations.dart';
import 'package:namaa/app/namaa_voice.dart';
import 'package:namaa/app/theme/identity_tokens.dart';
import 'package:namaa/app/theme/namaa_theme.dart';
import 'package:namaa/app/widgets/namaa_glass.dart';
import 'package:namaa/app/widgets/namaa_theme_change.dart';
import 'package:namaa/app/widgets/namaa_toast.dart';
import 'package:namaa/foundation/account/about_user.dart';
import 'package:namaa/foundation/account/account_cubit.dart';
import 'package:namaa/foundation/settings/device_settings.dart';
import 'package:namaa/foundation/settings/device_settings_cubit.dart';

/// Root of the Namaa app: what surrounds every place of [router].
class NamaaApp extends StatelessWidget {
  const NamaaApp({
    super.key,
    required this.router,
    required this.settings,
    required this.account,
  });

  final GoRouter router;
  final DeviceSettingsCubit settings;
  final AccountCubit account;

  /// System bars blend into the page instead of showing grey or black strips.
  SystemUiOverlayStyle _systemBars(BuildContext context) {
    final style = Theme.of(context).brightness == Brightness.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;
    return style.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: IdentityColors.of(context).background,
      systemNavigationBarIconBrightness: style.statusBarIconBrightness,
    );
  }

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider.value(value: settings),
      BlocProvider.value(value: account),
      BlocProvider(lazy: false, create: (_) => NamaaVoice(account)),
    ],
    child: BlocBuilder<DeviceSettingsCubit, DeviceSettings>(
      builder: (context, settings) => BlocBuilder<NamaaVoice, Gender?>(
        builder: (context, voice) => _app(context, settings, voice),
      ),
    ),
  );

  Widget _app(BuildContext context, DeviceSettings settings, Gender? voice) =>
      MaterialApp.router(
        title: 'Namaa',
        debugShowCheckedModeBanner: false,
        theme: namaaTheme(Brightness.light),
        darkTheme: namaaTheme(Brightness.dark),
        themeMode: settings.theme,
        themeAnimationStyle: AnimationStyle.noAnimation,
        locale: switch (settings.language) {
          null => null,
          final language => Locale(language),
        },
        supportedLocales: namaaLocales,
        localizationsDelegates: namaaLocalizationsFor(voice),
        routerConfig: router,
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: _systemBars(context),
          child: AppIconKeeper(
            icon: settings.icon,
            child: NamaaEffects(
              solidGlass: settings.solidGlass,
              haptics: settings.haptics,
              child: NamaaThemeChange(child: NamaaToasts(child: child!)),
            ),
          ),
        ),
      );
}
