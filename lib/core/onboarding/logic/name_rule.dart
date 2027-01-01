import 'package:flutter/widgets.dart';

/// As a person counts them.
const nameLimit = 20;

enum NameRefusal { notALetter, tooLong }

/// What is left of a written name, and what did not enter it and why.
typedef CleanName = ({String text, String refused, NameRefusal? reason});

final _letter = RegExp(r'\p{L}', unicode: true);
// Marks and the two joiners, without the selectors of emoji variations.
final _mark = RegExp(
  r'(?![\u{FE00}-\u{FE0F}\u{E0100}-\u{E01EF}])[\p{M}\u200C\u200D]',
  unicode: true,
);
final _space = RegExp(r'\s', unicode: true);
// Invisible, such as the direction marks that come with copied Arabic.
final _format = RegExp(r'\p{Cf}', unicode: true);

/// The line that stretches an Arabic word. It is a letter, but no name begins
/// with it.
const _kashida = '\u0640';
final _separatorAtEnd = RegExp(r"[ \-'’]$");

/// The name in [raw], which was [before] until this edit. One separator may
/// stand at the end, for the next word is still to come.
CleanName cleanName(String raw, {String before = ''}) {
  var (text, refused) = _letters(raw);
  NameRefusal? reason;
  if (refused.isNotEmpty) {
    reason = NameRefusal.notALetter;
    if (!_separatorAtEnd.hasMatch(before)) text = endName(text);
  }
  if (text.characters.length > nameLimit) {
    text = text.characters.take(nameLimit).toString();
    reason ??= NameRefusal.tooLong;
  }
  return (text: _capital(text), refused: refused, reason: reason);
}

/// A name whose field was left: no separator at its end.
String endName(String name) => name.replaceFirst(_separatorAtEnd, '');

/// The one piece that Google sends, as a first and a family name.
({String first, String family}) splitWholeName(String whole) {
  final words = [
    for (final word in whole.split(_space))
      if (endName(_letters(word).$1) case final name when name.isNotEmpty) name,
  ];
  if (words.isEmpty) return (first: '', family: '');
  return (first: _fit(words.take(1)), family: _fit(words.skip(1)));
}

/// As many whole [words] as a field takes.
String _fit(Iterable<String> words) {
  var name = '';
  for (final word in words) {
    final longer = name.isEmpty ? word : '$name $word';
    if (longer.characters.length > nameLimit) {
      if (name.isEmpty) {
        name = endName(word.characters.take(nameLimit).toString());
      }
      break;
    }
    name = longer;
  }
  return _capital(name);
}

/// The letters of [raw] with one separator between two of them, and what was
/// neither.
(String, String) _letters(String raw) {
  final text = StringBuffer(), refused = StringBuffer();
  var afterLetter = false, separated = false, refusing = false;
  for (final rune in raw.runes) {
    final char = String.fromCharCode(rune);
    if (_letter.hasMatch(char) && (char != _kashida || text.isNotEmpty) ||
        afterLetter && _mark.hasMatch(char)) {
      text.write(char);
      afterLetter = true;
      separated = false;
      refusing = false;
      continue;
    }
    if (_format.hasMatch(char)) {
      // Dropped without a word. Inside what is refused it stays, so that an
      // emoji that it joins is shown whole.
      if (refusing) refused.write(char);
      continue;
    }
    refusing = false;
    afterLetter = false;
    final space = _space.hasMatch(char);
    if (space || "-'’".contains(char)) {
      // A second one in a row, or one before any letter, is just dropped.
      if (text.isNotEmpty && !separated) {
        text.write(space ? ' ' : char);
        separated = true;
      }
    } else {
      refused.write(char);
      refusing = true;
    }
  }
  return ('$text', '$refused');
}

/// With a capital first letter, unless its capital is longer, as of `ß`. It
/// does not depend on the language of the device.
String _capital(String name) {
  if (name.isEmpty) return name;
  final first = name.characters.first, capital = first.toUpperCase();
  if (capital.runes.length != first.runes.length) return name;
  return '$capital${name.substring(first.length)}';
}
