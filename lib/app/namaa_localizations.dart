import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:namaa/l10n/namaa_strings.dart';

/// Everything the app needs to speak Arabic and English. The list inside
/// [NamaaStrings] belongs to the old Material library, so it is not used.
const List<LocalizationsDelegate<dynamic>> namaaLocalizations = [
  NamaaStrings.delegate,
  ...GlobalMaterialLocalizations.delegates,
];
