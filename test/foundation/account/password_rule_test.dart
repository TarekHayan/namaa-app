import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/foundation/account/password_rule.dart';

void main() {
  const length = PasswordRule.length;
  const number = PasswordRule.number;
  const symbol = PasswordRule.symbol;

  for (final (password, met) in [
    ('', <PasswordRule>{}),
    ('namaa', <PasswordRule>{}),
    ('12345678', {length, number}),
    ('n1!', {number, symbol}),
    ('abcd#123', {length, number, symbol}),
    // Letters are not asked for.
    ('2580147!', {length, number, symbol}),
    // Any language: its digits and its marks count, its letters do not.
    ('كلمةسر٣!', {length, number, symbol}),
    ('كلمة٢٠٢٦', {length, number}),
    ('نماء؟', {symbol}),
    // A space is no symbol, and neither is a mark that nobody sees.
    ('namaa 2026', {length, number}),
    ('namaa202\u200f', {length, number}),
    // What a person sees as one is one.
    ('👨‍👩‍👧1234567', {length, number, symbol}),
    ('👨‍👩‍👧123456', {number, symbol}),
    ('1️⃣', {number, symbol}),
    // The stroke that only draws a word longer.
    ('كلـمة', <PasswordRule>{}),
  ]) {
    test('"$password" has ${met.map((rule) => rule.name).join(' and ')}', () {
      expect(PasswordRule.metBy(password), met);
    });
  }
}
