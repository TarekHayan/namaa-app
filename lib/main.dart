import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/launch_screen.dart';
import 'package:namaa/app/namaa_localizations.dart';
import 'package:namaa/app/theme/identity_tokens.dart';
import 'package:namaa/app/theme/namaa_motion.dart';
import 'package:namaa/app/theme/namaa_theme.dart';
import 'package:namaa/app/widgets/namaa_glass.dart';
import 'package:namaa/app/widgets/namaa_theme_change.dart';
import 'package:namaa/app/widgets/namaa_toast.dart';
import 'package:namaa/app/widgets/namaa_window.dart';
import 'package:namaa/l10n/namaa_strings.dart';

Future<void> main() async {
  await NamaaWindow.start();
  runApp(const NamaaApp());
}

/// Root of the Namaa app: the launch animation, then the first screen.
///
/// The first screen is a placeholder until the first product screen lands.
class NamaaApp extends StatefulWidget {
  const NamaaApp({super.key});

  @override
  State<NamaaApp> createState() => _NamaaAppState();
}

class _NamaaAppState extends State<NamaaApp> {
  bool _launching = true;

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
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Namaa',
      debugShowCheckedModeBanner: false,
      theme: namaaTheme(Brightness.light),
      darkTheme: namaaTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      themeAnimationStyle: AnimationStyle.noAnimation,
      supportedLocales: NamaaStrings.supportedLocales,
      localizationsDelegates: namaaLocalizations,
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: _systemBars(context),
        child: NamaaThemeChange(child: NamaaToasts(child: child!)),
      ),
      home: Stack(
        children: [
          if (_launching) const Positioned.fill(child: NamaaGlassWarmUp()),
          AnimatedSwitcher(
            duration: NamaaMotion.of(context, IdentityMotion.launchFade),
            child: _launching
                ? LaunchScreen(onDone: () => setState(() => _launching = false))
                : const Scaffold(body: Center(child: Text('Namaa'))),
          ),
          const Material(
            type: MaterialType.transparency,
            child: NamaaWindowBar(),
          ),
        ],
      ),
    );
  }
}
