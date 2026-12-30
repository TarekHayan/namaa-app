import 'package:material_ui/material_ui.dart' show StringCharacters;

/// What a new password has to have.
enum PasswordRule {
  length,
  number,
  symbol;

  static const leastLength = 8;

  /// A digit of any script, Arabic ones too.
  static final _number = RegExp(r'\p{Nd}', unicode: true);

  /// A mark that is seen: not a space, a letter or an invisible mark.
  static final _symbol = RegExp(r'[\p{P}\p{S}\u20E3]', unicode: true);

  static Set<PasswordRule> metBy(String password) => {
    if (password.characters.length >= leastLength) length,
    if (_number.hasMatch(password)) number,
    if (_symbol.hasMatch(password)) symbol,
  };
}
