import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/core/onboarding/logic/name_rule.dart';

void main() {
  String clean(String raw, {String before = ''}) =>
      cleanName(raw, before: before).text;

  test('letters of any language stay, with their marks and joiners', () {
    for (final name in [
      'طارق',
      'مُحَمَّد',
      'José',
      'Jose\u0301',
      'Андрей',
      'प्रिया',
      'می\u200cرا',
      '李',
    ]) {
      final result = cleanName(name);
      expect(result.text, name);
      expect(result.refused, '');
      expect(result.reason, isNull);
    }
  });

  test('digits, emoji and symbols do not enter and are told', () {
    final result = cleanName('Om4ar_!');
    expect(result.text, 'Omar');
    expect(result.refused, '4_!');
    expect(result.reason, NameRefusal.notALetter);
  });

  test('a pasted emoji with its hidden signs leaves nothing', () {
    for (final emoji in [
      '❤\uFE0F',
      '👨\u200d👩\u200d👧',
      '✌🏽',
      '1\uFE0F\u20E3',
    ]) {
      expect(clean(emoji), '', reason: emoji);
    }
    expect(clean('a\uFE0F'), 'A');
    expect(clean('a\u{E0100}'), 'A');
    expect(clean('\u064e\u200d'), '');
  });

  test('the kashida does not begin a name', () {
    expect(clean('ـ'), '');
    expect(clean('ـــ'), '');
    expect(clean('ـسارة'), 'سارة');
    expect(clean('مـحمد'), 'مـحمد');
  });

  test('invisible format characters are dropped without a word', () {
    for (final raw in [
      '\u200Fسارة',
      'سا\u200Eرة',
      'سارة\u2069',
      '\uFEFFسارة',
    ]) {
      final result = cleanName(raw);
      expect((result.text, result.refused, result.reason), ('سارة', '', null));
    }
    // An emoji stays whole in what was refused.
    expect(cleanName('👨\u200d👩').refused, '👨\u200d👩');
  });

  test('between two letters stands one space, hyphen or apostrophe', () {
    expect(clean('عبد الرحمن'), 'عبد الرحمن');
    expect(clean('Al-Sayed'), 'Al-Sayed');
    expect(clean("O'Brien"), "O'Brien");
    expect(clean('O’Brien'), 'O’Brien');
    expect(clean('a\t\n b'), 'A b');
    expect(clean("  -'a--'  b"), 'A-b');
    expect(cleanName('a  b').reason, isNull);
  });

  test('one separator may stand at the end until the field is left', () {
    expect(clean('سارة '), 'سارة ');
    expect(clean('Al--'), 'Al-');
    expect(endName('سارة '), 'سارة');
    expect(endName('Al-'), 'Al');
    expect(endName('Al'), 'Al');
  });

  test('a refusal takes the separator it left behind', () {
    expect(clean('سارة 7'), 'سارة');
    expect(clean('سارة 7', before: 'سارة '), 'سارة ');
  });

  test('at most 20 characters as a person counts them', () {
    expect(clean('a' * 20), 'A${'a' * 19}');
    expect(cleanName('a' * 20).reason, isNull);
    final long = cleanName('b\u0301' * 21);
    expect(long.text, 'B\u0301${'b\u0301' * 19}');
    expect(long.reason, NameRefusal.tooLong);
    expect(cleanName('${'a' * 21}7').reason, NameRefusal.notALetter);
  });

  test('the first letter is a capital one, where one letter is', () {
    expect(clean('omar'), 'Omar');
    expect(clean('al-sayed'), 'Al-sayed');
    expect(clean('mcDonald'), 'McDonald');
    expect(clean('ismail'), 'Ismail');
    expect(clean('ßa'), 'ßa');
    expect(clean('éa'), 'Éa');
  });

  test('the name of Google is split into first and family name', () {
    expect(splitWholeName('tarek hayan'), (first: 'Tarek', family: 'Hayan'));
    expect(splitWholeName('  Ali  van  der Berg '), (
      first: 'Ali',
      family: 'Van der Berg',
    ));
    expect(splitWholeName('Sara'), (first: 'Sara', family: ''));
    expect(splitWholeName('Sara 7 😀 Ali-'), (first: 'Sara', family: 'Ali'));
    expect(splitWholeName('123'), (first: '', family: ''));
  });

  test('a long name of Google is cut at the last whole word that fits', () {
    expect(splitWholeName('${'a' * 25} Abcdefghij Klmnopqrs Tu'), (
      first: 'A${'a' * 19}',
      family: 'Abcdefghij Klmnopqrs',
    ));
    expect(splitWholeName('A ${'b' * 25} C').family, 'B${'b' * 19}');
    expect(splitWholeName('A Abcdefghij Klmnopqrstu').family, 'Abcdefghij');
  });
}
