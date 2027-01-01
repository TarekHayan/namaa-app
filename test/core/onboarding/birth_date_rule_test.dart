import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/core/onboarding/logic/birth_date_rule.dart';
import 'package:namaa/foundation/account/about_user.dart';

void main() {
  final today = DateTime(2026, 12, 31);

  DateCheck check(String day, String month, String year, [DateTime? on]) =>
      checkBirthDate((day: day, month: month, year: year), on ?? today);
  DateState state(String day, String month, String year, [DateTime? on]) =>
      check(day, month, year, on).state;

  test('Arabic and Persian digits become 0 to 9', () {
    expect(westernDigits('٠١٢٣٤٥٦٧٨٩'), '0123456789');
    expect(westernDigits('۰۱۲۳۴۵۶۷۸۹'), '0123456789');
    expect(westernDigits('a1/٢'), 'a1/2');
  });

  test('a number that can never be right does not enter', () {
    bool day(String text) => canStand(DateBox.day, text, today);
    bool month(String text) => canStand(DateBox.month, text, today);
    bool year(String text) => canStand(DateBox.year, text, today);
    expect(['', '0', '9', '05', '31'].every(day), isTrue);
    expect(['00', '32', '123', 'a'].any(day), isFalse);
    expect(['0', '9', '12'].every(month), isTrue);
    expect(['00', '13'].any(month), isFalse);
    // 1906 to 2026.
    expect(['1', '19', '190', '1906', '2', '20', '2026'].every(year), isTrue);
    expect(['0', '3', '18', '1905', '203', '2027', '20260'].any(year), isFalse);
  });

  test('a full box lets the next one take over', () {
    expect(isFull(DateBox.day, '3'), isFalse);
    expect(isFull(DateBox.day, '4'), isTrue);
    expect(isFull(DateBox.day, '03'), isTrue);
    expect(isFull(DateBox.month, '1'), isFalse);
    expect(isFull(DateBox.month, '2'), isTrue);
    expect(isFull(DateBox.month, '01'), isTrue);
    expect(isFull(DateBox.year, '199'), isFalse);
    expect(isFull(DateBox.year, '1998'), isTrue);
    expect(isFull(DateBox.day, ''), isFalse);
  });

  test('a pasted whole date is read, day first', () {
    for (final text in [
      '23/12/1998',
      '23-12-1998',
      '23.12.1998',
      ' 23 12 1998 ',
      '٢٣/١٢/١٩٩٨',
    ]) {
      expect(readWholeDate(text, today), (
        day: '23',
        month: '12',
        year: '1998',
      ), reason: text);
    }
    for (final text in [
      '1998/12/23',
      '23/12/98',
      '23/13/1998',
      '23/12/1800',
      '23a12a1998',
      '23',
    ]) {
      expect(readWholeDate(text, today), isNull, reason: text);
    }
  });

  test('empty boxes are fine to leave, a whole date gives the day', () {
    expect(state('', '', ''), DateState.empty);
    final fine = check('5', '2', '1998');
    expect(fine.state, DateState.fine);
    expect(fine.date, const BirthDate(1998, 2, 5));
  });

  test('a day that its month does not have is said at once', () {
    expect(check('31', '4', ''), (
      state: DateState.noSuchDay,
      date: null,
      saysYear: false,
    ));
    expect(check('31', '4', '1998').saysYear, isFalse);
    expect(check('30', '2', '').state, DateState.noSuchDay);
    expect(state('29', '2', ''), DateState.noYear);
    expect(state('29', '2', '19'), DateState.incomplete);
    expect(state('29', '2', '2000'), DateState.fine);
    expect(check('29', '2', '1900', DateTime(2000)), (
      state: DateState.noSuchDay,
      date: null,
      saysYear: true,
    ));
  });

  test('what is missing is told', () {
    expect(state('23', '12', ''), DateState.noYear);
    expect(state('23', '12', '199'), DateState.incomplete);
    expect(state('23', '', ''), DateState.incomplete);
    expect(state('', '', '1998'), DateState.incomplete);
    expect(state('0', '1', '1998'), DateState.incomplete);
  });

  test('from 120 years ago until today, both days included', () {
    expect(state('31', '12', '2026'), DateState.fine);
    expect(state('31', '12', '1906'), DateState.fine);
    expect(state('30', '12', '1906'), DateState.outOfRange);
    final earlier = DateTime(2026, 6, 15);
    expect(state('16', '6', '2026', earlier), DateState.outOfRange);
    expect(state('14', '6', '1906', earlier), DateState.outOfRange);
    expect(state('15', '6', '1906', earlier), DateState.fine);
  });
}
