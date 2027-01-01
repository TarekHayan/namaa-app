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

  @override
  String get accountEmail => 'Email';

  @override
  String get accountPassword => 'Password';

  @override
  String get accountEmailHint => 'name@mail.com';

  @override
  String get passwordRuleLength => '8+ characters';

  @override
  String get passwordRuleNumber => 'Number';

  @override
  String get passwordRuleSymbol => 'Symbol';

  @override
  String passwordRuleMet(String rule) {
    return '$rule, met';
  }

  @override
  String passwordRuleNotMet(String rule) {
    return '$rule, not met yet';
  }

  @override
  String passwordRuleMissing(String rule) {
    return '$rule, missing';
  }

  @override
  String get accountCreateButton => 'Create account';

  @override
  String get accountCreateBusy => 'Creating';

  @override
  String get accountOr => 'or';

  @override
  String get accountOrWith => 'or continue with';

  @override
  String get accountGoogle => 'Continue with Google';

  @override
  String get accountApple => 'Continue with Apple';

  @override
  String get accountHaveOne => 'Have an account?';

  @override
  String get accountGoSignIn => 'Sign in';

  @override
  String get accountTermsStart => 'By going on, you agree to';

  @override
  String get accountTerms => 'the terms';

  @override
  String get accountTermsAnd => 'and';

  @override
  String get accountPrivacy => 'the privacy policy';

  @override
  String get accountEmailWrongForm =>
      'This email is not written correctly. Check it.';

  @override
  String get accountEmailTaken => 'This email already has an account.';

  @override
  String get accountEmailTakenGo => 'Sign in with it';

  @override
  String get accountPasswordLeaked =>
      'This password has leaked before. Choose another.';

  @override
  String get accountPasswordLong =>
      'The password is too long. Make it a little shorter.';

  @override
  String get commonOffline =>
      'No internet. What you wrote is still here. Try again when it is back.';

  @override
  String get commonTooMany => 'Too many tries. Wait a little, then try again.';

  @override
  String get commonUnexpected => 'Something went wrong. Try again.';

  @override
  String get codeTitle => 'Enter the code';

  @override
  String get codeTextCreate => 'We sent a 6-digit code to';

  @override
  String get codeChangeEmail => 'Change';

  @override
  String get codeChecking => 'Checking the code';

  @override
  String get codeWrong => 'That code is wrong. Check it and try again.';

  @override
  String get codeExpired => 'That code has expired. Ask for a new one.';

  @override
  String get codeNewSent => 'We sent a new code.';

  @override
  String get codeResendIn => 'No code yet? A new one in';

  @override
  String get codeResend => 'Send a new code';

  @override
  String get codeLabel => 'Code';

  @override
  String get signInTitle => 'Sign in to your account';

  @override
  String get signInText => 'Everything is where you left it.';

  @override
  String get signInSafety =>
      'You were signed out for safety. If your password changed, use the new one.';

  @override
  String get signInButton => 'Sign in';

  @override
  String get signInBusy => 'Signing in';

  @override
  String get signInPasswordEmpty => 'Write your password.';

  @override
  String get signInWrong =>
      'The email or the password is wrong. If you used Google before, continue with it.';

  @override
  String get signInForgot => 'Forgot your password?';

  @override
  String get signInNoAccount => 'No account yet?';

  @override
  String get signInGoCreate => 'Create account';

  @override
  String get codeTextConfirm =>
      'Confirm your email first. We sent a new code to';

  @override
  String get codeTextForgot =>
      'If this email has an account, you will get a code.';

  @override
  String get googleTitle => 'Continue in your browser';

  @override
  String get googleText =>
      'We opened the sign-in page. When you finish, Namaa goes on by itself.';

  @override
  String get googleAgain => 'Open the browser again';

  @override
  String get googleCancel => 'Cancel';

  @override
  String get googleDoneTitle => 'Go back to Namaa';

  @override
  String get googleDoneText => 'You can close this page.';

  @override
  String get forgotTitle => 'Forgot your password?';

  @override
  String get forgotText => 'Write your email, and we send you a code.';

  @override
  String get forgotButton => 'Send the code';

  @override
  String get forgotBusy => 'Sending';

  @override
  String get forgotRemembered => 'Remembered it?';

  @override
  String get newPasswordTitle => 'Choose a new password';

  @override
  String get newPasswordText =>
      'You will be signed out on all your other devices.';

  @override
  String get newPasswordButton => 'Save and sign in';

  @override
  String get newPasswordBusy => 'Saving';

  @override
  String get readyTitle => 'Getting your account ready';

  @override
  String get readyText => 'This happens only the first time on this device.';

  @override
  String get readyOfflineTitle => 'No internet';

  @override
  String get readyOfflineText =>
      'Your data is safe. We go on as soon as you are back online.';

  @override
  String get readyOfflineTry => 'Try now';

  @override
  String get readyFailedTitle => 'Something went wrong';

  @override
  String get readyFailedText => 'Your data is safe. Try again.';

  @override
  String get readyFailedTry => 'Try again';

  @override
  String get signOutButton => 'Sign out';

  @override
  String get signOutTitle => 'Sign out of your account?';

  @override
  String get signOutSaved =>
      'Your things are saved to your account. They will be waiting when you come back.';

  @override
  String get signOutStay => 'Stay';

  @override
  String get signOutBusy => 'Signing out';

  @override
  String get signOutAllSaved => 'All saved.';

  @override
  String signOutSavesFirst(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count things are not saved yet. We save them to your account first, then sign you out.',
      one: '1 thing is not saved yet. We save it to your account first, then sign you out.',
    );
    return '$_temp0';
  }

  @override
  String signOutSaving(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Saving $count things',
      one: 'Saving the last one',
    );
    return '$_temp0';
  }

  @override
  String get signOutSavingOnly => 'Saving it';

  @override
  String signOutOffline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count things are not saved to your account yet. They stay on this device until you sign in here again.',
      one: '1 thing is not saved to your account yet. It stays on this device until you sign in here again.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingOpeningWord1 => 'Let’s get';

  @override
  String get onboardingOpeningWord2 => 'to know';

  @override
  String get onboardingOpeningWord3 => 'you';

  @override
  String get onboardingOpeningSentence => 'Let’s get to know you';

  @override
  String get onboardingNameTitle => 'What’s your name?';

  @override
  String get onboardingFirstNameLabel => 'First name';

  @override
  String get onboardingFamilyNameLabel => 'Family name';

  @override
  String get onboardingFirstNameGhost => 'First';

  @override
  String get onboardingFamilyNameGhost => 'Family';

  @override
  String get onboardingFirstNameMissing => 'Write your first name';

  @override
  String get onboardingFamilyNameMissing => 'Write your family name';

  @override
  String get onboardingNameLettersOnly => 'Letters only in a name';

  @override
  String get onboardingNameTooLong => '20 letters at most';

  @override
  String get onboardingMainButton => 'Let’s keep going';

  @override
  String get onboardingMainButtonDone => 'Saved';

  @override
  String get onboardingNotYourAccount => 'Not your account?';

  @override
  String get onboardingSignOutLink => 'Sign out';

  @override
  String get onboardingGenderTitle => 'How should we talk to you?';

  @override
  String get onboardingGenderMale => 'Male';

  @override
  String get onboardingGenderFemale => 'Female';

  @override
  String get onboardingBirthTitle => 'When is your birthday?';

  @override
  String get onboardingBirthDay => 'Day';

  @override
  String get onboardingBirthMonth => 'Month';

  @override
  String get onboardingBirthYear => 'Year';

  @override
  String get onboardingBirthOptional => 'Optional.';

  @override
  String get onboardingBirthWhy => 'So we can wish you a happy birthday';

  @override
  String get onboardingBirthClear => 'Clear the date';

  @override
  String get onboardingBirthYearMissing => 'Add the year too';

  @override
  String get onboardingBirthNotComplete => 'This date is not complete';

  @override
  String get onboardingBirthNotRight => 'This date is not right';

  @override
  String get onboardingBirthYearDigits => 'Four digits, like 1998';

  @override
  String onboardingBirthNoSuchDay(String month, String day) {
    return 'There is no $day in $month';
  }

  @override
  String onboardingBirthNoSuchDayInYear(String month, String year, String day) {
    return 'There is no $day in $month $year';
  }

  @override
  String get onboardingGreeting => 'Nice to meet you,';
}
