import 'package:namaa/foundation/account/about_user.dart';

/// How far back a birth date can be.
const oldestAge = 120;

enum DateBox { day, month, year }

/// The texts of the three boxes.
typedef DateTexts = ({String day, String month, String year});

enum DateState {
  empty,
  fine,

  /// The month does not have this day.
  noSuchDay,
  noYear,
  incomplete,

  /// Before the oldest age, or after today.
  outOfRange,
}

/// What the three boxes hold. [date] is there when [state] is fine, and
/// [saysYear] when the year belongs in the sentence about a day that the
/// month does not have.
typedef DateCheck = ({DateState state, BirthDate? date, bool saysYear});

final _digits = RegExp(r'^\d*$');
final _whole = RegExp(r'^\s*(\d{1,2})[\s/.\-]+(\d{1,2})[\s/.\-]+(\d{4})\s*$');

/// With the Arabic and Persian digits as 0 to 9.
String westernDigits(String text) => text.replaceAllMapped(
  RegExp('[\u0660-\u0669\u06F0-\u06F9]'),
  (digit) => '${digit[0]!.codeUnitAt(0) & 0xF}',
);

/// Whether [text] can be in [box]: what can never become right does not enter.
bool canStand(DateBox box, String text, DateTime today) {
  if (!_digits.hasMatch(text)) return false;
  if (box == DateBox.year) {
    if (text.length > 4) return false;
    // Each digit leaves a year of the range within reach.
    for (var end = 1; end <= text.length; end++) {
      final start = text.substring(0, end);
      if (int.parse(start.padRight(4, '9')) < today.year - oldestAge ||
          int.parse(start.padRight(4, '0')) > today.year) {
        return false;
      }
    }
    return true;
  }
  // A single 0 is the start of a number such as 05.
  if (text.length < 2) return true;
  final number = int.parse(text);
  return text.length == 2 &&
      number >= 1 &&
      number <= (box == DateBox.day ? 31 : 12);
}

/// Whether nothing can follow in [box].
bool isFull(DateBox box, String text) => switch (box) {
  DateBox.year => text.length == 4,
  DateBox.day => text.length == 2 || (int.tryParse(text) ?? 0) > 3,
  DateBox.month => text.length == 2 || (int.tryParse(text) ?? 0) > 1,
};

/// A whole date pasted at once, day first, or null.
DateTexts? readWholeDate(String text, DateTime today) {
  final parts = _whole.firstMatch(westernDigits(text));
  if (parts == null) return null;
  final day = parts[1]!, month = parts[2]!, year = parts[3]!;
  if (!canStand(DateBox.day, day, today) ||
      !canStand(DateBox.month, month, today) ||
      !canStand(DateBox.year, year, today)) {
    return null;
  }
  return (day: day, month: month, year: year);
}

DateCheck checkBirthDate(DateTexts texts, DateTime today) {
  DateCheck said(DateState state, {BirthDate? date, bool saysYear = false}) =>
      (state: state, date: date, saysYear: saysYear);
  if (texts.day.isEmpty && texts.month.isEmpty && texts.year.isEmpty) {
    return said(DateState.empty);
  }
  final day = int.tryParse(texts.day) ?? 0;
  final month = int.tryParse(texts.month) ?? 0;
  final year = texts.year.length == 4 ? int.tryParse(texts.year) ?? 0 : 0;
  if (day > 0 && month > 0) {
    // Without a year February may still be the one of a leap year.
    final days = DateTime.utc(year == 0 ? 2000 : year, month + 1, 0).day;
    if (day > days) {
      return said(DateState.noSuchDay, saysYear: month == 2 && year != 0);
    }
    if (texts.year.isEmpty) return said(DateState.noYear);
  }
  if (day == 0 || month == 0 || year == 0) return said(DateState.incomplete);
  int number(int y, int m, int d) => y * 10000 + m * 100 + d;
  final written = number(year, month, day);
  final last = number(today.year, today.month, today.day);
  if (written > last || written < last - oldestAge * 10000) {
    return said(DateState.outOfRange);
  }
  return said(DateState.fine, date: BirthDate(year, month, day));
}
