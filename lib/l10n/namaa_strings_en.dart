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

  @override
  String get welcomePlantTitle => 'Welcome to Namaa';

  @override
  String get welcomePlantText => 'Everything in your day, in one app.';

  @override
  String get welcomePiecesTitle => 'Instead of an app for everything';

  @override
  String get welcomePiecesText => 'Tasks, worship, money, training and more.';

  @override
  String get welcomeChooseTitle => 'Choose only what you need';

  @override
  String get welcomeChooseText => 'The rest is there when you need it.';

  @override
  String get welcomeFriendsTitle => 'On your own, or with friends';

  @override
  String get welcomeFriendsText => 'Share a project, or race to a goal.';

  @override
  String get welcomeOfflineTitle => 'No internet? Keep going';

  @override
  String get welcomeOfflineText => 'Your work is saved on your device.';

  @override
  String get welcomeEndTitle => 'Your whole life, in one place';

  @override
  String get welcomeEndText => 'Start today, and run your life with a tap.';

  @override
  String get welcomePiecesDone => 'Now your whole day is in front of you.';

  @override
  String welcomeChoosePicked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count things? That works.',
      two: 'Only two? That works.',
      one: 'Just one? That works.',
    );
    return '$_temp0';
  }

  @override
  String get welcomeChoosePickedAll => 'All of it? That works too.';

  @override
  String get welcomeRaceWonAlone => 'You got there on your own. Well done!';

  @override
  String get welcomeRaceWonFirst => 'You got there first. Well done!';

  @override
  String get welcomeRaceLostSara => 'Sara beat you this time. Again?';

  @override
  String get welcomeRaceLostMarwan => 'Marwan beat you this time. Again?';

  @override
  String get welcomeRaceLostLaila => 'Laila beat you this time. Again?';

  @override
  String get welcomeOfflineBack =>
      'Back online. Your work is on your phone and computer.';

  @override
  String get welcomePieceTasks => 'Tasks';

  @override
  String get welcomePieceWorship => 'Worship';

  @override
  String get welcomePieceMoney => 'Money';

  @override
  String get welcomePieceTraining => 'Training';

  @override
  String get welcomePieceDates => 'Dates';

  @override
  String get welcomePieceProjects => 'Projects';

  @override
  String get welcomePieceReading => 'Reading';

  @override
  String get welcomePieceHabits => 'Habits';

  @override
  String get welcomeSharedProject => 'Shared project';

  @override
  String get welcomeRaceToGoal => 'Race to a goal';

  @override
  String get welcomeMe => 'Me';

  @override
  String get welcomeFriendSara => 'Sara';

  @override
  String get welcomeFriendSaraInitial => 'S';

  @override
  String get welcomeFriendMarwan => 'Marwan';

  @override
  String get welcomeFriendMarwanInitial => 'M';

  @override
  String get welcomeFriendLaila => 'Laila';

  @override
  String get welcomeFriendLailaInitial => 'L';

  @override
  String get welcomeOffline => 'Offline';

  @override
  String get welcomeOnline => 'Back online';

  @override
  String get welcomeHintPhonePlant => 'Touch the plant';

  @override
  String get welcomeHintPhonePieces => 'Swipe across the pieces';

  @override
  String get welcomeHintPhonePiecesShake => 'Or shake to gather them all';

  @override
  String get welcomeHintPhoneChoose => 'Tap what matters to you';

  @override
  String get welcomeHintPhoneChooseShake => 'Or shake, and we pick for you';

  @override
  String get welcomeHintPhoneFriends => 'Pick a friend to race';

  @override
  String get welcomeHintPhoneRace => 'Tap fast to run';

  @override
  String get welcomeHintPhoneRaceShake => 'Or shake. Each shake is a step';

  @override
  String get welcomeHintPhoneTick => 'Tick any task';

  @override
  String get welcomeHintPhoneInternet => 'Tap the internet sign';

  @override
  String get welcomeHintDesktopPlant => 'Move near the plant, then click';

  @override
  String get welcomeHintDesktopPlantSpace => 'sways it';

  @override
  String get welcomeHintDesktopPieces => 'Drag any piece into place';

  @override
  String get welcomeHintDesktopPiecesSpace => 'gathers them all';

  @override
  String get welcomeHintDesktopChoose =>
      'Click what matters, or type its number';

  @override
  String get welcomeHintDesktopChooseSpace => 'picks for you';

  @override
  String get welcomeHintDesktopFriends => 'Pick a friend, or type their number';

  @override
  String get welcomeHintDesktopRace => 'Click fast to run';

  @override
  String get welcomeHintDesktopRaceSpace => 'each press is a step';

  @override
  String get welcomeHintDesktopTick => 'Tick any task';

  @override
  String get welcomeHintDesktopInternet => 'Click the internet sign';

  @override
  String get welcomeHintDesktopInternetSpace => 'brings it back';

  @override
  String get welcomeKeySpace => 'Space';

  @override
  String get welcomeKeyEnter => 'Enter';

  @override
  String get welcomeContinue => 'Continue';

  @override
  String get welcomeStart => 'Start';

  @override
  String get welcomeLanguageSwitch => 'عربي';

  @override
  String get welcomeInternetLabel => 'Internet';

  @override
  String get accountCreateTitle => 'Create your account';

  @override
  String get accountCreateText =>
      'So your things stay with you on every device.';
}
