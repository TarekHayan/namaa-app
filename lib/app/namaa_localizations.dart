import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:namaa/foundation/account/about_user.dart';
import 'package:namaa/l10n/namaa_strings.dart';

/// Everything the app needs to speak Arabic and English. The list inside
/// [NamaaStrings] belongs to the old Material library, so it is not used.
const List<LocalizationsDelegate<dynamic>> namaaLocalizations = [
  NamaaStrings.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

/// [namaaLocalizations], with the words that speak to [voice].
List<LocalizationsDelegate<dynamic>> namaaLocalizationsFor(Gender? voice) => [
  _VoicedStrings(voice),
  ...GlobalMaterialLocalizations.delegates,
];

/// The languages of the app. The generated list also holds the Arabic of a
/// man and of a woman, which are not languages.
final List<Locale> namaaLocales = [
  for (final locale in NamaaStrings.supportedLocales)
    if (locale.scriptCode == null) locale,
];

/// The usual words, or in Arabic the set of [voice]. The locale stays the same.
class _VoicedStrings extends LocalizationsDelegate<NamaaStrings> {
  const _VoicedStrings(this.voice);

  final Gender? voice;

  @override
  bool isSupported(Locale locale) => NamaaStrings.delegate.isSupported(locale);

  @override
  Future<NamaaStrings> load(Locale locale) {
    final voice = this.voice;
    if (voice == null || locale.languageCode != 'ar') {
      return NamaaStrings.delegate.load(locale);
    }
    return SynchronousFuture(
      lookupNamaaStrings(
        Locale.fromSubtags(
          languageCode: 'ar',
          scriptCode: switch (voice) {
            Gender.male => 'Masc',
            Gender.female => 'Femn',
          },
        ),
      ),
    );
  }

  @override
  bool shouldReload(_VoicedStrings old) => old.voice != voice;
}
