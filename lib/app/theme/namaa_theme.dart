import 'package:material_ui/material_ui.dart';
import 'package:namaa/app/theme/namaa_colors.dart';
import 'package:namaa/app/theme/namaa_dimens.dart';
import 'package:namaa/app/theme/namaa_text.dart';

ThemeData namaaTheme(Brightness brightness) {
  final colors = brightness == Brightness.dark
      ? NamaaColors.dark
      : NamaaColors.light;
  return ThemeData(
    brightness: brightness,
    colorScheme: _scheme(brightness, colors),
    scaffoldBackgroundColor: colors.bg,
    fontFamily: NamaaText.family,
    textTheme: _textTheme.apply(
      bodyColor: colors.text,
      displayColor: colors.text,
    ),
    iconTheme: IconThemeData(color: colors.text, size: NamaaIconSize.md),
    extensions: [colors],
  );
}

/// Every role is one of our tokens, so no default Material color shows up.
ColorScheme _scheme(Brightness brightness, NamaaColors c) => ColorScheme(
  brightness: brightness,
  primary: c.primary,
  onPrimary: c.onPrimary,
  primaryContainer: c.fill,
  onPrimaryContainer: c.text,
  primaryFixed: c.fill,
  primaryFixedDim: c.fill,
  onPrimaryFixed: c.text,
  onPrimaryFixedVariant: c.text2,
  secondary: c.text,
  onSecondary: c.bg,
  secondaryContainer: c.fill,
  onSecondaryContainer: c.text,
  secondaryFixed: c.fill,
  secondaryFixedDim: c.fill,
  onSecondaryFixed: c.text,
  onSecondaryFixedVariant: c.text2,
  tertiary: c.text,
  onTertiary: c.bg,
  tertiaryContainer: c.fill,
  onTertiaryContainer: c.text,
  tertiaryFixed: c.fill,
  tertiaryFixedDim: c.fill,
  onTertiaryFixed: c.text,
  onTertiaryFixedVariant: c.text2,
  error: c.danger,
  onError: c.bg,
  errorContainer: c.fill,
  onErrorContainer: c.danger,
  surface: c.bg,
  onSurface: c.text,
  surfaceDim: c.bg,
  surfaceBright: c.window,
  surfaceContainerLowest: c.bg,
  surfaceContainerLow: c.card,
  surfaceContainer: c.card,
  surfaceContainerHigh: c.window,
  surfaceContainerHighest: c.fill,
  onSurfaceVariant: c.text2,
  outline: c.line,
  outlineVariant: c.border,
  shadow: Colors.black,
  scrim: Colors.black,
  inverseSurface: c.text,
  onInverseSurface: c.bg,
  inversePrimary: c.bg,
  surfaceTint: Colors.transparent,
);

const _textTheme = TextTheme(
  displayLarge: NamaaText.display,
  displayMedium: NamaaText.display,
  displaySmall: NamaaText.title1,
  headlineLarge: NamaaText.title1,
  headlineMedium: NamaaText.title1,
  headlineSmall: NamaaText.title2,
  titleLarge: NamaaText.title2,
  titleMedium: NamaaText.title3,
  titleSmall: NamaaText.label,
  bodyLarge: NamaaText.body,
  bodyMedium: NamaaText.body,
  bodySmall: NamaaText.small,
  labelLarge: NamaaText.label,
  labelMedium: NamaaText.caption,
  labelSmall: NamaaText.caption,
);
