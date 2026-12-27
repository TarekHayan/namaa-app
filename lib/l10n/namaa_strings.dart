import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'namaa_strings_ar.dart';
import 'namaa_strings_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of NamaaStrings
/// returned by `NamaaStrings.of(context)`.
///
/// Applications need to include `NamaaStrings.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/namaa_strings.dart';
///
/// return MaterialApp(
///   localizationsDelegates: NamaaStrings.localizationsDelegates,
///   supportedLocales: NamaaStrings.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the NamaaStrings.supportedLocales
/// property.
abstract class NamaaStrings {
  NamaaStrings(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static NamaaStrings of(BuildContext context) {
    return Localizations.of<NamaaStrings>(context, NamaaStrings)!;
  }

  static const LocalizationsDelegate<NamaaStrings> delegate =
      _NamaaStringsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @comma.
  ///
  /// In ar, this message translates to:
  /// **'، '**
  String get comma;

  /// No description provided for @done.
  ///
  /// In ar, this message translates to:
  /// **'تم'**
  String get done;

  /// No description provided for @cancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In ar, this message translates to:
  /// **'اقفل'**
  String get close;

  /// No description provided for @clear.
  ///
  /// In ar, this message translates to:
  /// **'امسح'**
  String get clear;

  /// No description provided for @clearAll.
  ///
  /// In ar, this message translates to:
  /// **'مسح الكل'**
  String get clearAll;

  /// No description provided for @back.
  ///
  /// In ar, this message translates to:
  /// **'رجوع'**
  String get back;

  /// No description provided for @retry.
  ///
  /// In ar, this message translates to:
  /// **'جرّب تاني'**
  String get retry;

  /// No description provided for @undo.
  ///
  /// In ar, this message translates to:
  /// **'رجّعها'**
  String get undo;

  /// No description provided for @loading.
  ///
  /// In ar, this message translates to:
  /// **'بيحمّل'**
  String get loading;

  /// No description provided for @saving.
  ///
  /// In ar, this message translates to:
  /// **'بيحفظ'**
  String get saving;

  /// No description provided for @saved.
  ///
  /// In ar, this message translates to:
  /// **'اتحفظت'**
  String get saved;

  /// No description provided for @editing.
  ///
  /// In ar, this message translates to:
  /// **'بيعدّل'**
  String get editing;

  /// No description provided for @deleting.
  ///
  /// In ar, this message translates to:
  /// **'بيحذف'**
  String get deleting;

  /// No description provided for @sharing.
  ///
  /// In ar, this message translates to:
  /// **'بيشارك'**
  String get sharing;

  /// No description provided for @searching.
  ///
  /// In ar, this message translates to:
  /// **'بيدوّر'**
  String get searching;

  /// No description provided for @edit.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get edit;

  /// No description provided for @delete.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get delete;

  /// No description provided for @moreActions.
  ///
  /// In ar, this message translates to:
  /// **'أوامر'**
  String get moreActions;

  /// No description provided for @showPassword.
  ///
  /// In ar, this message translates to:
  /// **'ورّيني كلمة السر'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In ar, this message translates to:
  /// **'اخفي كلمة السر'**
  String get hidePassword;

  /// No description provided for @today.
  ///
  /// In ar, this message translates to:
  /// **'النهارده'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In ar, this message translates to:
  /// **'بكرة'**
  String get tomorrow;

  /// No description provided for @nextSaturday.
  ///
  /// In ar, this message translates to:
  /// **'السبت الجاي'**
  String get nextSaturday;

  /// No description provided for @inAWeek.
  ///
  /// In ar, this message translates to:
  /// **'بعد أسبوع'**
  String get inAWeek;

  /// No description provided for @inAMonth.
  ///
  /// In ar, this message translates to:
  /// **'بعد شهر'**
  String get inAMonth;

  /// No description provided for @previousMonth.
  ///
  /// In ar, this message translates to:
  /// **'الشهر اللي فات'**
  String get previousMonth;

  /// No description provided for @nextMonth.
  ///
  /// In ar, this message translates to:
  /// **'الشهر الجاي'**
  String get nextMonth;

  /// No description provided for @previousYear.
  ///
  /// In ar, this message translates to:
  /// **'السنة اللي فاتت'**
  String get previousYear;

  /// No description provided for @nextYear.
  ///
  /// In ar, this message translates to:
  /// **'السنة الجاية'**
  String get nextYear;

  /// No description provided for @markDone.
  ///
  /// In ar, this message translates to:
  /// **'علّم إنها خلصت'**
  String get markDone;

  /// No description provided for @optional.
  ///
  /// In ar, this message translates to:
  /// **'اختياري'**
  String get optional;

  /// No description provided for @dateEmpty.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ فاضي. اختار اليوم'**
  String get dateEmpty;

  /// No description provided for @dateUnclear.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ مش مفهوم. اكتبه كده: 23/12/2026'**
  String get dateUnclear;

  /// No description provided for @datePast.
  ///
  /// In ar, this message translates to:
  /// **'اليوم ده فات. اختار النهارده أو بعده'**
  String get datePast;

  /// No description provided for @chooseDate.
  ///
  /// In ar, this message translates to:
  /// **'اختار التاريخ'**
  String get chooseDate;

  /// No description provided for @chooseTime.
  ///
  /// In ar, this message translates to:
  /// **'اختار الوقت'**
  String get chooseTime;

  /// No description provided for @now.
  ///
  /// In ar, this message translates to:
  /// **'دلوقتي'**
  String get now;

  /// No description provided for @inAnHour.
  ///
  /// In ar, this message translates to:
  /// **'بعد ساعة'**
  String get inAnHour;

  /// No description provided for @morning.
  ///
  /// In ar, this message translates to:
  /// **'صباحًا'**
  String get morning;

  /// No description provided for @evening.
  ///
  /// In ar, this message translates to:
  /// **'مساءً'**
  String get evening;

  /// No description provided for @am.
  ///
  /// In ar, this message translates to:
  /// **'ص'**
  String get am;

  /// No description provided for @pm.
  ///
  /// In ar, this message translates to:
  /// **'م'**
  String get pm;

  /// No description provided for @hour.
  ///
  /// In ar, this message translates to:
  /// **'الساعة'**
  String get hour;

  /// No description provided for @minute.
  ///
  /// In ar, this message translates to:
  /// **'الدقيقة'**
  String get minute;

  /// No description provided for @timeUnclear.
  ///
  /// In ar, this message translates to:
  /// **'الوقت مش مفهوم. اكتبه كده: 4:52'**
  String get timeUnclear;

  /// No description provided for @progressDone.
  ///
  /// In ar, this message translates to:
  /// **'خلص'**
  String get progressDone;

  /// No description provided for @progressStopped.
  ///
  /// In ar, this message translates to:
  /// **'وقف. جرّب تاني'**
  String get progressStopped;

  /// No description provided for @appName.
  ///
  /// In ar, this message translates to:
  /// **'نماء'**
  String get appName;

  /// No description provided for @add.
  ///
  /// In ar, this message translates to:
  /// **'ضيف'**
  String get add;

  /// No description provided for @morePlaces.
  ///
  /// In ar, this message translates to:
  /// **'أماكن تانية'**
  String get morePlaces;

  /// No description provided for @settings.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get settings;

  /// No description provided for @openSidebar.
  ///
  /// In ar, this message translates to:
  /// **'افتح الشريط'**
  String get openSidebar;

  /// No description provided for @foldSidebar.
  ///
  /// In ar, this message translates to:
  /// **'اقفل الشريط'**
  String get foldSidebar;

  /// No description provided for @previousTabs.
  ///
  /// In ar, this message translates to:
  /// **'التبويبات اللي قبل'**
  String get previousTabs;

  /// No description provided for @nextTabs.
  ///
  /// In ar, this message translates to:
  /// **'التبويبات اللي بعد'**
  String get nextTabs;

  /// No description provided for @windowMinimize.
  ///
  /// In ar, this message translates to:
  /// **'صغّر'**
  String get windowMinimize;

  /// No description provided for @windowMaximize.
  ///
  /// In ar, this message translates to:
  /// **'كبّر'**
  String get windowMaximize;

  /// No description provided for @windowRestore.
  ///
  /// In ar, this message translates to:
  /// **'رجّع الحجم'**
  String get windowRestore;

  /// No description provided for @windowClose.
  ///
  /// In ar, this message translates to:
  /// **'اقفل'**
  String get windowClose;

  /// No description provided for @pageMissing.
  ///
  /// In ar, this message translates to:
  /// **'الصفحة دي مش موجودة'**
  String get pageMissing;

  /// No description provided for @pageMissingHint.
  ///
  /// In ar, this message translates to:
  /// **'ارجع وكمّل عادي'**
  String get pageMissingHint;

  /// No description provided for @accountFailed.
  ///
  /// In ar, this message translates to:
  /// **'حسابك مفتحش'**
  String get accountFailed;

  /// No description provided for @accountFailedHint.
  ///
  /// In ar, this message translates to:
  /// **'بياناتك لسه موجودة على الجهاز'**
  String get accountFailedHint;

  /// No description provided for @newItems.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{حاجة جديدة} =2{حاجتين جداد} few{{count} حاجات جديدة} other{{count} حاجة جديدة}}'**
  String newItems(int count);
}

class _NamaaStringsDelegate extends LocalizationsDelegate<NamaaStrings> {
  const _NamaaStringsDelegate();

  @override
  Future<NamaaStrings> load(Locale locale) {
    return SynchronousFuture<NamaaStrings>(lookupNamaaStrings(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_NamaaStringsDelegate old) => false;
}

NamaaStrings lookupNamaaStrings(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return NamaaStringsAr();
    case 'en':
      return NamaaStringsEn();
  }

  throw FlutterError(
    'NamaaStrings.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
