// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'namaa_strings.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class NamaaStringsEn extends NamaaStrings {
  NamaaStringsEn([String locale = 'en']) : super(locale);

  @override
  String get comma => ', ';

  @override
  String get done => 'Done';

  @override
  String get cancel => 'Cancel';

  @override
  String get close => 'Close';

  @override
  String get clear => 'Clear';

  @override
  String get clearAll => 'Clear all';

  @override
  String get back => 'Back';

  @override
  String get retry => 'Try again';

  @override
  String get undo => 'Undo';

  @override
  String get loading => 'Loading';

  @override
  String get saving => 'Saving';

  @override
  String get saved => 'Saved';

  @override
  String get editing => 'Editing';

  @override
  String get deleting => 'Deleting';

  @override
  String get sharing => 'Sharing';

  @override
  String get searching => 'Searching';

  @override
  String get edit => 'Edit';

  @override
  String get delete => 'Delete';

  @override
  String get moreActions => 'Actions';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get today => 'Today';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String get nextSaturday => 'Next Saturday';

  @override
  String get inAWeek => 'In a week';

  @override
  String get inAMonth => 'In a month';

  @override
  String get previousMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String get previousYear => 'Previous year';

  @override
  String get nextYear => 'Next year';

  @override
  String get markDone => 'Mark as done';

  @override
  String get optional => 'optional';

  @override
  String get dateEmpty => 'The date is empty. Choose a day';

  @override
  String get dateUnclear => 'This date is not clear. Write it like 23/12/2026';

  @override
  String get datePast => 'This day has passed. Choose today or later';

  @override
  String get chooseDate => 'Choose a date';

  @override
  String get chooseTime => 'Choose a time';

  @override
  String get now => 'Now';

  @override
  String get inAnHour => 'In an hour';

  @override
  String get morning => 'Morning';

  @override
  String get evening => 'Evening';

  @override
  String get am => 'AM';

  @override
  String get pm => 'PM';

  @override
  String get hour => 'Hour';

  @override
  String get minute => 'Minute';

  @override
  String get timeUnclear => 'This time is not clear. Write it like 4:52';

  @override
  String get progressDone => 'Done';

  @override
  String get progressStopped => 'Stopped. Try again';

  @override
  String get appName => 'Namaa';

  @override
  String get add => 'Add';

  @override
  String get morePlaces => 'More places';

  @override
  String get settings => 'Settings';

  @override
  String get openSidebar => 'Expand';

  @override
  String get foldSidebar => 'Collapse';

  @override
  String get previousTabs => 'Previous tabs';

  @override
  String get nextTabs => 'More tabs';

  @override
  String get windowMinimize => 'Minimize';

  @override
  String get windowMaximize => 'Maximize';

  @override
  String get windowRestore => 'Restore';

  @override
  String get windowClose => 'Close';

  @override
  String get pageMissing => 'This page does not exist';

  @override
  String get pageMissingHint => 'Go back and carry on';

  @override
  String get accountFailed => 'Your account did not open';

  @override
  String get accountFailedHint => 'Your data is still on this device';

  @override
  String newItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new items',
      one: '1 new item',
    );
    return '$_temp0';
  }
}
