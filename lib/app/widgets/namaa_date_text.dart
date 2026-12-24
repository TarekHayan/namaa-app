import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show DateUtils, TimeOfDay;
import 'package:namaa/app/widgets/namaa_field.dart';

/// Midnight of today by default. Days are compared without their time.
DateTime namaaDay(DateTime date) => DateUtils.dateOnly(date);

DateTime namaaAddDays(DateTime day, int days) =>
    DateTime(day.year, day.month, day.day + days);

/// The same day in another month, or the last day of a shorter month.
DateTime namaaAddMonths(DateTime day, int months) {
  final last = DateTime(day.year, day.month + months + 1, 0);
  return DateTime(
    last.year,
    last.month,
    day.day > last.day ? last.day : day.day,
  );
}

/// The next Saturday, never today.
DateTime namaaNextSaturday(DateTime today) {
  final days = (DateTime.saturday - today.weekday) % 7;
  return namaaAddDays(today, days == 0 ? 7 : days);
}

/// Understands `23/12/2026`, `23/12`, `23-12` and words such as "tomorrow", in
/// both languages. Null means it is not clear.
///
/// Without a year it takes the nearest coming day, or the nearest past day when
/// [past] is true.
DateTime? namaaParseDate(
  String text, {
  required DateTime today,
  bool past = false,
}) {
  final typed = namaaWesternDigits(text).trim().toLowerCase();
  final word = typed
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll(RegExp(r'\s+'), ' ');
  switch (word) {
    case 'النهارده' || 'انهارده' || 'اليوم' || 'today':
      return today;
    case 'بكره' || 'بكرا' || 'غدا' || 'tomorrow':
      return namaaAddDays(today, 1);
    case 'امبارح' || 'امس' || 'yesterday':
      return namaaAddDays(today, -1);
    case 'السبت الجاي' || 'السبت' || 'next saturday' || 'saturday':
      return namaaNextSaturday(today);
    case 'بعد اسبوع' || 'in a week' || 'next week':
      return namaaAddDays(today, 7);
    case 'بعد شهر' || 'in a month' || 'next month':
      return namaaAddMonths(today, 1);
  }
  final parts = RegExp(
    r'^(\d{1,2})\s*[/\-.\s]\s*(\d{1,2})(?:\s*[/\-.\s]\s*(\d{4}|\d{2}))?$',
  ).firstMatch(typed);
  if (parts == null) return null;
  final day = int.parse(parts[1]!);
  final month = int.parse(parts[2]!);
  if (parts[3] case final typedYear?) {
    final year = int.parse(typedYear);
    return _date(year < 100 ? 2000 + year : year, month, day);
  }
  // 29 February may need a few years to come again.
  for (var i = 0; i < 9; i++) {
    final date = _date(today.year + (past ? -i : i), month, day);
    if (date == null) continue;
    if (past ? !date.isAfter(today) : !date.isBefore(today)) return date;
  }
  return null;
}

DateTime? _date(int year, int month, int day) {
  final date = DateTime(year, month, day);
  return date.month == month && date.day == day ? date : null;
}

/// How a chosen date is written inside a desktop field.
String namaaDateText(DateTime date) => '${date.day}/${date.month}/${date.year}';

@immutable
class NamaaTypedTime {
  const NamaaTypedTime(this.time, {required this.halfWasTyped});

  final TimeOfDay time;

  /// False when morning or evening was only guessed.
  final bool halfWasTyped;
}

/// Understands `4:52`, `452`, `4`, `4م`, `4 pm` and `16:52`. Null means it is
/// not clear.
///
/// Without a half, 12 and 1 to 6 are PM, and 7 to 11 are AM.
NamaaTypedTime? namaaParseTime(String text) {
  final typed = namaaWesternDigits(text).trim().toLowerCase();
  final parts = RegExp(
    r'^(\d{1,2})(?:\s*[:.]\s*(\d{2})|(\d{2}))?\s*(ص|م|am|pm|a|p)?$',
  ).firstMatch(typed);
  if (parts == null) return null;
  final hour = int.parse(parts[1]!);
  final minute = int.parse(parts[2] ?? parts[3] ?? '0');
  final half = parts[4];
  if (hour > 23 || minute > 59) return null;
  if (half != null) {
    if (hour < 1 || hour > 12) return null;
    final pm = half == 'م' || half.startsWith('p');
    return NamaaTypedTime(
      TimeOfDay(hour: hour % 12 + (pm ? 12 : 0), minute: minute),
      halfWasTyped: true,
    );
  }
  if (hour == 0 || hour > 12) {
    return NamaaTypedTime(
      TimeOfDay(hour: hour, minute: minute),
      halfWasTyped: true,
    );
  }
  final pm = hour == 12 || hour <= 6;
  return NamaaTypedTime(
    TimeOfDay(hour: hour % 12 + (pm ? 12 : 0), minute: minute),
    halfWasTyped: false,
  );
}

/// `4:52`, without its half.
String namaaTimeText(TimeOfDay time) =>
    '${time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod}:'
    '${time.minute.toString().padLeft(2, '0')}';

const _months = {
  'ar': [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', //
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ],
  'en': [
    'January', 'February', 'March', 'April', 'May', 'June', //
    'July', 'August', 'September', 'October', 'November', 'December',
  ],
};

// From Monday, as DateTime.weekday counts.
const _weekdays = {
  'ar': [
    'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', //
    'الأحد',
  ],
  'en': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
};

const _weekdayLetters = {
  'ar': ['ن', 'ث', 'ر', 'خ', 'ج', 'س', 'ح'],
  'en': ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'],
};

String _language(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ar' ? 'ar' : 'en';

String namaaMonthName(BuildContext context, int month, {bool short = false}) {
  final language = _language(context);
  final name = _months[language]![month - 1];
  return short && language == 'en' ? name.substring(0, 3) : name;
}

String namaaWeekdayName(BuildContext context, int weekday) =>
    _weekdays[_language(context)]![weekday - 1];

String namaaWeekdayLetter(BuildContext context, int weekday) =>
    _weekdayLetters[_language(context)]![weekday - 1];

/// A whole date in words, such as "الأربعاء 23 ديسمبر 2026".
String namaaLongDate(BuildContext context, DateTime date) =>
    '${namaaWeekdayName(context, date.weekday)} ${date.day} '
    '${namaaMonthName(context, date.month, short: true)} ${date.year}';
