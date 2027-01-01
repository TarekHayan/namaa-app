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
    Locale.fromSubtags(languageCode: 'ar', scriptCode: 'Femn'),
    Locale.fromSubtags(languageCode: 'ar', scriptCode: 'Masc'),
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

  /// No description provided for @welcomePlantTitle.
  ///
  /// In ar, this message translates to:
  /// **'أهلًا بيك في نماء'**
  String get welcomePlantTitle;

  /// No description provided for @welcomePlantText.
  ///
  /// In ar, this message translates to:
  /// **'كل حاجة في يومك جوه تطبيق واحد.'**
  String get welcomePlantText;

  /// No description provided for @welcomePiecesTitle.
  ///
  /// In ar, this message translates to:
  /// **'بدل تطبيق لكل حاجة'**
  String get welcomePiecesTitle;

  /// No description provided for @welcomePiecesText.
  ///
  /// In ar, this message translates to:
  /// **'مهامك وعبادتك وفلوسك وتمرينك، وأكتر.'**
  String get welcomePiecesText;

  /// No description provided for @welcomeChooseTitle.
  ///
  /// In ar, this message translates to:
  /// **'اختار اللي تحتاجه بس'**
  String get welcomeChooseTitle;

  /// No description provided for @welcomeChooseText.
  ///
  /// In ar, this message translates to:
  /// **'والباقي موجود لما تحتاجه.'**
  String get welcomeChooseText;

  /// No description provided for @welcomeFriendsTitle.
  ///
  /// In ar, this message translates to:
  /// **'لوحدك أو مع أصحابك'**
  String get welcomeFriendsTitle;

  /// No description provided for @welcomeFriendsText.
  ///
  /// In ar, this message translates to:
  /// **'شاركهم في مشروع أو سابقهم لهدف.'**
  String get welcomeFriendsText;

  /// No description provided for @welcomeOfflineTitle.
  ///
  /// In ar, this message translates to:
  /// **'مفيش نت؟ كمّل عادي'**
  String get welcomeOfflineTitle;

  /// No description provided for @welcomeOfflineText.
  ///
  /// In ar, this message translates to:
  /// **'شغلك محفوظ على جهازك.'**
  String get welcomeOfflineText;

  /// No description provided for @welcomeEndTitle.
  ///
  /// In ar, this message translates to:
  /// **'حياتك كلها في مكان واحد'**
  String get welcomeEndTitle;

  /// No description provided for @welcomeEndText.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ النهاردة، ودير حياتك بدوسة.'**
  String get welcomeEndText;

  /// No description provided for @welcomePiecesDone.
  ///
  /// In ar, this message translates to:
  /// **'كده يومك كله قدامك.'**
  String get welcomePiecesDone;

  /// No description provided for @welcomeChoosePicked.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{حاجة واحدة بس؟ ينفع.} =2{حاجتين بس؟ ينفع.} other{{count} حاجات؟ ينفع.}}'**
  String welcomeChoosePicked(int count);

  /// No description provided for @welcomeChoosePickedAll.
  ///
  /// In ar, this message translates to:
  /// **'كله مع بعض؟ ينفع.'**
  String get welcomeChoosePickedAll;

  /// No description provided for @welcomeRaceWonAlone.
  ///
  /// In ar, this message translates to:
  /// **'وصلت لوحدك. عاش!'**
  String get welcomeRaceWonAlone;

  /// No description provided for @welcomeRaceWonFirst.
  ///
  /// In ar, this message translates to:
  /// **'وصلت الأول. عاش!'**
  String get welcomeRaceWonFirst;

  /// No description provided for @welcomeRaceLostSara.
  ///
  /// In ar, this message translates to:
  /// **'سارة سبقتك المرة دي. تجرّب تاني؟'**
  String get welcomeRaceLostSara;

  /// No description provided for @welcomeRaceLostMarwan.
  ///
  /// In ar, this message translates to:
  /// **'مروان سبقك المرة دي. تجرّب تاني؟'**
  String get welcomeRaceLostMarwan;

  /// No description provided for @welcomeRaceLostLaila.
  ///
  /// In ar, this message translates to:
  /// **'ليلى سبقتك المرة دي. تجرّب تاني؟'**
  String get welcomeRaceLostLaila;

  /// No description provided for @welcomeOfflineBack.
  ///
  /// In ar, this message translates to:
  /// **'النت رجع، وشغلك بقى على الموبايل والكمبيوتر.'**
  String get welcomeOfflineBack;

  /// No description provided for @welcomePieceTasks.
  ///
  /// In ar, this message translates to:
  /// **'مهام'**
  String get welcomePieceTasks;

  /// No description provided for @welcomePieceWorship.
  ///
  /// In ar, this message translates to:
  /// **'عبادة'**
  String get welcomePieceWorship;

  /// No description provided for @welcomePieceMoney.
  ///
  /// In ar, this message translates to:
  /// **'فلوس'**
  String get welcomePieceMoney;

  /// No description provided for @welcomePieceTraining.
  ///
  /// In ar, this message translates to:
  /// **'تمرين'**
  String get welcomePieceTraining;

  /// No description provided for @welcomePieceDates.
  ///
  /// In ar, this message translates to:
  /// **'مواعيد'**
  String get welcomePieceDates;

  /// No description provided for @welcomePieceProjects.
  ///
  /// In ar, this message translates to:
  /// **'مشاريع'**
  String get welcomePieceProjects;

  /// No description provided for @welcomePieceReading.
  ///
  /// In ar, this message translates to:
  /// **'قراءة'**
  String get welcomePieceReading;

  /// No description provided for @welcomePieceHabits.
  ///
  /// In ar, this message translates to:
  /// **'عادات'**
  String get welcomePieceHabits;

  /// No description provided for @welcomeSharedProject.
  ///
  /// In ar, this message translates to:
  /// **'مشروع مشترك'**
  String get welcomeSharedProject;

  /// No description provided for @welcomeRaceToGoal.
  ///
  /// In ar, this message translates to:
  /// **'سباق لهدف'**
  String get welcomeRaceToGoal;

  /// No description provided for @welcomeMe.
  ///
  /// In ar, this message translates to:
  /// **'أنا'**
  String get welcomeMe;

  /// No description provided for @welcomeFriendSara.
  ///
  /// In ar, this message translates to:
  /// **'سارة'**
  String get welcomeFriendSara;

  /// No description provided for @welcomeFriendSaraInitial.
  ///
  /// In ar, this message translates to:
  /// **'س'**
  String get welcomeFriendSaraInitial;

  /// No description provided for @welcomeFriendMarwan.
  ///
  /// In ar, this message translates to:
  /// **'مروان'**
  String get welcomeFriendMarwan;

  /// No description provided for @welcomeFriendMarwanInitial.
  ///
  /// In ar, this message translates to:
  /// **'م'**
  String get welcomeFriendMarwanInitial;

  /// No description provided for @welcomeFriendLaila.
  ///
  /// In ar, this message translates to:
  /// **'ليلى'**
  String get welcomeFriendLaila;

  /// No description provided for @welcomeFriendLailaInitial.
  ///
  /// In ar, this message translates to:
  /// **'ل'**
  String get welcomeFriendLailaInitial;

  /// No description provided for @welcomeOffline.
  ///
  /// In ar, this message translates to:
  /// **'مفيش نت'**
  String get welcomeOffline;

  /// No description provided for @welcomeOnline.
  ///
  /// In ar, this message translates to:
  /// **'النت رجع'**
  String get welcomeOnline;

  /// No description provided for @welcomeHintPhonePlant.
  ///
  /// In ar, this message translates to:
  /// **'المس النبتة'**
  String get welcomeHintPhonePlant;

  /// No description provided for @welcomeHintPhonePieces.
  ///
  /// In ar, this message translates to:
  /// **'مرّر صباعك على القطع'**
  String get welcomeHintPhonePieces;

  /// No description provided for @welcomeHintPhonePiecesShake.
  ///
  /// In ar, this message translates to:
  /// **'أو رجّ الموبايل وهتتجمع كلها'**
  String get welcomeHintPhonePiecesShake;

  /// No description provided for @welcomeHintPhoneChoose.
  ///
  /// In ar, this message translates to:
  /// **'دوس على اللي يهمك'**
  String get welcomeHintPhoneChoose;

  /// No description provided for @welcomeHintPhoneChooseShake.
  ///
  /// In ar, this message translates to:
  /// **'أو رجّ الموبايل وإحنا نختار لك'**
  String get welcomeHintPhoneChooseShake;

  /// No description provided for @welcomeHintPhoneFriends.
  ///
  /// In ar, this message translates to:
  /// **'اختار صاحب تسابقه'**
  String get welcomeHintPhoneFriends;

  /// No description provided for @welcomeHintPhoneRace.
  ///
  /// In ar, this message translates to:
  /// **'دوس بسرعة عشان تجري'**
  String get welcomeHintPhoneRace;

  /// No description provided for @welcomeHintPhoneRaceShake.
  ///
  /// In ar, this message translates to:
  /// **'أو رجّ الموبايل، كل رجّة بخطوة'**
  String get welcomeHintPhoneRaceShake;

  /// No description provided for @welcomeHintPhoneTick.
  ///
  /// In ar, this message translates to:
  /// **'علّم على أي مهمة'**
  String get welcomeHintPhoneTick;

  /// No description provided for @welcomeHintPhoneInternet.
  ///
  /// In ar, this message translates to:
  /// **'دوس على علامة النت'**
  String get welcomeHintPhoneInternet;

  /// No description provided for @welcomeHintDesktopPlant.
  ///
  /// In ar, this message translates to:
  /// **'قرّب من النبتة ودوس عليها'**
  String get welcomeHintDesktopPlant;

  /// No description provided for @welcomeHintDesktopPlantSpace.
  ///
  /// In ar, this message translates to:
  /// **'تهزها'**
  String get welcomeHintDesktopPlantSpace;

  /// No description provided for @welcomeHintDesktopPieces.
  ///
  /// In ar, this message translates to:
  /// **'اسحب أي قطعة لمكانها'**
  String get welcomeHintDesktopPieces;

  /// No description provided for @welcomeHintDesktopPiecesSpace.
  ///
  /// In ar, this message translates to:
  /// **'تجمعها كلها'**
  String get welcomeHintDesktopPiecesSpace;

  /// No description provided for @welcomeHintDesktopChoose.
  ///
  /// In ar, this message translates to:
  /// **'دوس على اللي يهمك أو اكتب رقمه'**
  String get welcomeHintDesktopChoose;

  /// No description provided for @welcomeHintDesktopChooseSpace.
  ///
  /// In ar, this message translates to:
  /// **'تختار لك'**
  String get welcomeHintDesktopChooseSpace;

  /// No description provided for @welcomeHintDesktopFriends.
  ///
  /// In ar, this message translates to:
  /// **'اختار صاحب تسابقه أو اكتب رقمه'**
  String get welcomeHintDesktopFriends;

  /// No description provided for @welcomeHintDesktopRace.
  ///
  /// In ar, this message translates to:
  /// **'دوس بسرعة عشان تجري'**
  String get welcomeHintDesktopRace;

  /// No description provided for @welcomeHintDesktopRaceSpace.
  ///
  /// In ar, this message translates to:
  /// **'كل دوسة بخطوة'**
  String get welcomeHintDesktopRaceSpace;

  /// No description provided for @welcomeHintDesktopTick.
  ///
  /// In ar, this message translates to:
  /// **'علّم على أي مهمة'**
  String get welcomeHintDesktopTick;

  /// No description provided for @welcomeHintDesktopInternet.
  ///
  /// In ar, this message translates to:
  /// **'دوس على علامة النت'**
  String get welcomeHintDesktopInternet;

  /// No description provided for @welcomeHintDesktopInternetSpace.
  ///
  /// In ar, this message translates to:
  /// **'ترجّع النت'**
  String get welcomeHintDesktopInternetSpace;

  /// No description provided for @welcomeKeySpace.
  ///
  /// In ar, this message translates to:
  /// **'مسافة'**
  String get welcomeKeySpace;

  /// No description provided for @welcomeKeyEnter.
  ///
  /// In ar, this message translates to:
  /// **'Enter'**
  String get welcomeKeyEnter;

  /// No description provided for @welcomeContinue.
  ///
  /// In ar, this message translates to:
  /// **'كمّل'**
  String get welcomeContinue;

  /// No description provided for @welcomeStart.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ'**
  String get welcomeStart;

  /// No description provided for @welcomeLanguageSwitch.
  ///
  /// In ar, this message translates to:
  /// **'English'**
  String get welcomeLanguageSwitch;

  /// No description provided for @welcomeInternetLabel.
  ///
  /// In ar, this message translates to:
  /// **'النت'**
  String get welcomeInternetLabel;

  /// No description provided for @accountCreateTitle.
  ///
  /// In ar, this message translates to:
  /// **'اعمل حسابك'**
  String get accountCreateTitle;

  /// No description provided for @accountCreateText.
  ///
  /// In ar, this message translates to:
  /// **'عشان حاجتك تفضل معاك على كل أجهزتك.'**
  String get accountCreateText;

  /// اسم الخانة
  ///
  /// In ar, this message translates to:
  /// **'الإيميل'**
  String get accountEmail;

  /// اسم الخانة
  ///
  /// In ar, this message translates to:
  /// **'كلمة السر'**
  String get accountPassword;

  /// مثال جوه الخانة الفاضية
  ///
  /// In ar, this message translates to:
  /// **'name@mail.com'**
  String get accountEmailHint;

  /// شرط تحت كلمة السر الجديدة
  ///
  /// In ar, this message translates to:
  /// **'8 حروف أو أكتر'**
  String get passwordRuleLength;

  /// شرط تحت كلمة السر الجديدة
  ///
  /// In ar, this message translates to:
  /// **'رقم'**
  String get passwordRuleNumber;

  /// شرط تحت كلمة السر الجديدة
  ///
  /// In ar, this message translates to:
  /// **'رمز زي #'**
  String get passwordRuleSymbol;

  /// لقارئ الشاشة
  ///
  /// In ar, this message translates to:
  /// **'{rule}، تمام'**
  String passwordRuleMet(String rule);

  /// لقارئ الشاشة
  ///
  /// In ar, this message translates to:
  /// **'{rule}، لسه'**
  String passwordRuleNotMet(String rule);

  /// لقارئ الشاشة
  ///
  /// In ar, this message translates to:
  /// **'{rule}، ناقص'**
  String passwordRuleMissing(String rule);

  /// No description provided for @accountCreateButton.
  ///
  /// In ar, this message translates to:
  /// **'اعمل حساب'**
  String get accountCreateButton;

  /// على الزرار وهو شغال
  ///
  /// In ar, this message translates to:
  /// **'بيعمل الحساب'**
  String get accountCreateBusy;

  /// الكمبيوتر وأندرويد
  ///
  /// In ar, this message translates to:
  /// **'أو'**
  String get accountOr;

  /// على iPhone، لما الزرارين أيقونات بس
  ///
  /// In ar, this message translates to:
  /// **'أو كمّل بحساب'**
  String get accountOrWith;

  /// على iPhone بيتقري لقارئ الشاشة بس
  ///
  /// In ar, this message translates to:
  /// **'كمّل بجوجل'**
  String get accountGoogle;

  /// أجهزة آبل بس
  ///
  /// In ar, this message translates to:
  /// **'كمّل بآبل'**
  String get accountApple;

  /// No description provided for @accountHaveOne.
  ///
  /// In ar, this message translates to:
  /// **'عندك حساب؟'**
  String get accountHaveOne;

  /// لينك
  ///
  /// In ar, this message translates to:
  /// **'ادخل'**
  String get accountGoSignIn;

  /// السطر مخفي دلوقتي
  ///
  /// In ar, this message translates to:
  /// **'لما تكمّل، إنت موافق على'**
  String get accountTermsStart;

  /// لينك
  ///
  /// In ar, this message translates to:
  /// **'الشروط'**
  String get accountTerms;

  /// في العربي لازقة في الكلمة اللي بعدها
  ///
  /// In ar, this message translates to:
  /// **'و'**
  String get accountTermsAnd;

  /// لينك
  ///
  /// In ar, this message translates to:
  /// **'سياسة الخصوصية'**
  String get accountPrivacy;

  /// No description provided for @accountEmailWrongForm.
  ///
  /// In ar, this message translates to:
  /// **'الإيميل مش مكتوب صح. راجعه.'**
  String get accountEmailWrongForm;

  /// No description provided for @accountEmailTaken.
  ///
  /// In ar, this message translates to:
  /// **'الإيميل ده ليه حساب.'**
  String get accountEmailTaken;

  /// لينك جنب الرسالة
  ///
  /// In ar, this message translates to:
  /// **'ادخل بيه'**
  String get accountEmailTakenGo;

  /// No description provided for @accountPasswordLeaked.
  ///
  /// In ar, this message translates to:
  /// **'كلمة السر دي اتسربت قبل كده. اختار غيرها.'**
  String get accountPasswordLeaked;

  /// No description provided for @accountPasswordLong.
  ///
  /// In ar, this message translates to:
  /// **'كلمة السر طويلة. قصّرها شوية.'**
  String get accountPasswordLong;

  /// No description provided for @commonOffline.
  ///
  /// In ar, this message translates to:
  /// **'مفيش نت. اللي كتبته لسه موجود، جرّب تاني لما يرجع.'**
  String get commonOffline;

  /// No description provided for @commonTooMany.
  ///
  /// In ar, this message translates to:
  /// **'جرّبت كتير. استنى شوية وجرّب تاني.'**
  String get commonTooMany;

  /// No description provided for @commonUnexpected.
  ///
  /// In ar, this message translates to:
  /// **'حصلت مشكلة. جرّب تاني.'**
  String get commonUnexpected;

  /// No description provided for @codeTitle.
  ///
  /// In ar, this message translates to:
  /// **'اكتب الكود'**
  String get codeTitle;

  /// No description provided for @codeTextCreate.
  ///
  /// In ar, this message translates to:
  /// **'بعتنا كود من 6 أرقام على'**
  String get codeTextCreate;

  /// No description provided for @codeChangeEmail.
  ///
  /// In ar, this message translates to:
  /// **'غيّره'**
  String get codeChangeEmail;

  /// No description provided for @codeChecking.
  ///
  /// In ar, this message translates to:
  /// **'بنتأكد من الكود'**
  String get codeChecking;

  /// No description provided for @codeWrong.
  ///
  /// In ar, this message translates to:
  /// **'الكود غلط. راجعه واكتبه تاني.'**
  String get codeWrong;

  /// No description provided for @codeExpired.
  ///
  /// In ar, this message translates to:
  /// **'الكود ده انتهى. اطلب كود جديد.'**
  String get codeExpired;

  /// No description provided for @codeNewSent.
  ///
  /// In ar, this message translates to:
  /// **'بعتنا كود جديد.'**
  String get codeNewSent;

  /// No description provided for @codeResendIn.
  ///
  /// In ar, this message translates to:
  /// **'ما وصلش؟ كود جديد بعد'**
  String get codeResendIn;

  /// No description provided for @codeResend.
  ///
  /// In ar, this message translates to:
  /// **'ابعت كود جديد'**
  String get codeResend;

  /// No description provided for @codeLabel.
  ///
  /// In ar, this message translates to:
  /// **'الكود'**
  String get codeLabel;

  /// No description provided for @signInTitle.
  ///
  /// In ar, this message translates to:
  /// **'ادخل على حسابك'**
  String get signInTitle;

  /// No description provided for @signInText.
  ///
  /// In ar, this message translates to:
  /// **'حاجتك زي ما سبتها.'**
  String get signInText;

  /// No description provided for @signInSafety.
  ///
  /// In ar, this message translates to:
  /// **'خرجت من حسابك للأمان. لو كلمة السر اتغيرت، ادخل بالجديدة.'**
  String get signInSafety;

  /// No description provided for @signInButton.
  ///
  /// In ar, this message translates to:
  /// **'ادخل'**
  String get signInButton;

  /// No description provided for @signInBusy.
  ///
  /// In ar, this message translates to:
  /// **'بيدخل'**
  String get signInBusy;

  /// No description provided for @signInPasswordEmpty.
  ///
  /// In ar, this message translates to:
  /// **'اكتب كلمة السر.'**
  String get signInPasswordEmpty;

  /// No description provided for @signInWrong.
  ///
  /// In ar, this message translates to:
  /// **'الإيميل أو كلمة السر غلط. لو دخلت قبل كده بجوجل، كمّل بيه.'**
  String get signInWrong;

  /// لينك تحت الخانة
  ///
  /// In ar, this message translates to:
  /// **'نسيت كلمة السر؟'**
  String get signInForgot;

  /// No description provided for @signInNoAccount.
  ///
  /// In ar, this message translates to:
  /// **'ما عندكش حساب؟'**
  String get signInNoAccount;

  /// لينك
  ///
  /// In ar, this message translates to:
  /// **'اعمل حساب'**
  String get signInGoCreate;

  /// لما يدخل بإيميل ما اتأكدش
  ///
  /// In ar, this message translates to:
  /// **'لازم تأكد الإيميل الأول. بعتنا كود جديد على'**
  String get codeTextConfirm;

  /// في نسيت كلمة السر
  ///
  /// In ar, this message translates to:
  /// **'لو الإيميل ده ليه حساب، هيوصلك كود.'**
  String get codeTextForgot;

  /// الكمبيوتر بس
  ///
  /// In ar, this message translates to:
  /// **'كمّل في المتصفح'**
  String get googleTitle;

  /// No description provided for @googleText.
  ///
  /// In ar, this message translates to:
  /// **'فتحنا لك صفحة الدخول. لما تخلّص، نماء هيكمّل لوحده.'**
  String get googleText;

  /// No description provided for @googleAgain.
  ///
  /// In ar, this message translates to:
  /// **'افتح المتصفح تاني'**
  String get googleAgain;

  /// No description provided for @googleCancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get googleCancel;

  /// في المتصفح، بعد ما يخلّص
  ///
  /// In ar, this message translates to:
  /// **'ارجع لنماء'**
  String get googleDoneTitle;

  /// تحت العنوان في المتصفح
  ///
  /// In ar, this message translates to:
  /// **'تقدر تقفل الصفحة دي.'**
  String get googleDoneText;

  /// No description provided for @forgotTitle.
  ///
  /// In ar, this message translates to:
  /// **'نسيت كلمة السر؟'**
  String get forgotTitle;

  /// No description provided for @forgotText.
  ///
  /// In ar, this message translates to:
  /// **'اكتب إيميلك، ونبعت لك كود.'**
  String get forgotText;

  /// No description provided for @forgotButton.
  ///
  /// In ar, this message translates to:
  /// **'ابعت الكود'**
  String get forgotButton;

  /// No description provided for @forgotBusy.
  ///
  /// In ar, this message translates to:
  /// **'بيبعت'**
  String get forgotBusy;

  /// No description provided for @forgotRemembered.
  ///
  /// In ar, this message translates to:
  /// **'افتكرتها؟'**
  String get forgotRemembered;

  /// No description provided for @newPasswordTitle.
  ///
  /// In ar, this message translates to:
  /// **'اختار كلمة سر جديدة'**
  String get newPasswordTitle;

  /// No description provided for @newPasswordText.
  ///
  /// In ar, this message translates to:
  /// **'هتخرج من حسابك على كل الأجهزة التانية.'**
  String get newPasswordText;

  /// No description provided for @newPasswordButton.
  ///
  /// In ar, this message translates to:
  /// **'احفظ وادخل'**
  String get newPasswordButton;

  /// No description provided for @newPasswordBusy.
  ///
  /// In ar, this message translates to:
  /// **'بيحفظ'**
  String get newPasswordBusy;

  /// No description provided for @readyTitle.
  ///
  /// In ar, this message translates to:
  /// **'بنجهّز حسابك'**
  String get readyTitle;

  /// No description provided for @readyText.
  ///
  /// In ar, this message translates to:
  /// **'بتحصل أول مرة بس على الجهاز ده.'**
  String get readyText;

  /// No description provided for @readyOfflineTitle.
  ///
  /// In ar, this message translates to:
  /// **'مفيش نت'**
  String get readyOfflineTitle;

  /// No description provided for @readyOfflineText.
  ///
  /// In ar, this message translates to:
  /// **'بياناتك محفوظة، وهنكمّل أول ما النت يرجع.'**
  String get readyOfflineText;

  /// No description provided for @readyOfflineTry.
  ///
  /// In ar, this message translates to:
  /// **'جرّب دلوقتي'**
  String get readyOfflineTry;

  /// No description provided for @readyFailedTitle.
  ///
  /// In ar, this message translates to:
  /// **'حصلت مشكلة'**
  String get readyFailedTitle;

  /// No description provided for @readyFailedText.
  ///
  /// In ar, this message translates to:
  /// **'بياناتك محفوظة. جرّب تاني.'**
  String get readyFailedText;

  /// No description provided for @readyFailedTry.
  ///
  /// In ar, this message translates to:
  /// **'جرّب تاني'**
  String get readyFailedTry;

  /// No description provided for @signOutButton.
  ///
  /// In ar, this message translates to:
  /// **'اخرج'**
  String get signOutButton;

  /// No description provided for @signOutTitle.
  ///
  /// In ar, this message translates to:
  /// **'تخرج من حسابك؟'**
  String get signOutTitle;

  /// No description provided for @signOutSaved.
  ///
  /// In ar, this message translates to:
  /// **'حاجتك محفوظة على حسابك، وهتلاقيها لما ترجع.'**
  String get signOutSaved;

  /// No description provided for @signOutStay.
  ///
  /// In ar, this message translates to:
  /// **'خليني'**
  String get signOutStay;

  /// No description provided for @signOutBusy.
  ///
  /// In ar, this message translates to:
  /// **'بيخرج'**
  String get signOutBusy;

  /// No description provided for @signOutAllSaved.
  ///
  /// In ar, this message translates to:
  /// **'كله اتحفظ.'**
  String get signOutAllSaved;

  /// فيه نت، وفيه حاجات ما اتحفظتش
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, one{فيه حاجة واحدة لسه ما اتحفظتش. هنحفظها على حسابك الأول، وبعدها تخرج.} two{فيه حاجتين لسه ما اتحفظوش. هنحفظهم على حسابك الأول، وبعدها تخرج.} few{فيه {count} حاجات لسه ما اتحفظتش. هنحفظها على حسابك الأول، وبعدها تخرج.} many{فيه {count} حاجة لسه ما اتحفظتش. هنحفظها على حسابك الأول، وبعدها تخرج.} other{فيه {count} حاجة لسه ما اتحفظتش. هنحفظها على حسابك الأول، وبعدها تخرج.}}'**
  String signOutSavesFirst(int count);

  /// العدد اللي فاضل، وبيقل
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, one{بنحفظ آخر حاجة} two{بنحفظ حاجتين} few{بنحفظ {count} حاجات} many{بنحفظ {count} حاجة} other{بنحفظ {count} حاجة}}'**
  String signOutSaving(int count);

  /// لو كانت حاجة واحدة من الأول
  ///
  /// In ar, this message translates to:
  /// **'بنحفظها'**
  String get signOutSavingOnly;

  /// مفيش نت، أو النت قطع وهو بيحفظ
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, one{فيه حاجة واحدة لسه ما اتحفظتش على حسابك. هتفضل على الجهاز ده لحد ما تدخل تاني منه.} two{فيه حاجتين لسه ما اتحفظوش على حسابك. هيفضلوا على الجهاز ده لحد ما تدخل تاني منه.} few{فيه {count} حاجات لسه ما اتحفظتش على حسابك. هتفضل على الجهاز ده لحد ما تدخل تاني منه.} many{فيه {count} حاجة لسه ما اتحفظتش على حسابك. هتفضل على الجهاز ده لحد ما تدخل تاني منه.} other{فيه {count} حاجة لسه ما اتحفظتش على حسابك. هتفضل على الجهاز ده لحد ما تدخل تاني منه.}}'**
  String signOutOffline(int count);

  /// Lead-in, the first word
  ///
  /// In ar, this message translates to:
  /// **'خلّينا'**
  String get onboardingOpeningWord1;

  /// In Arabic it stretches after the letter ain
  ///
  /// In ar, this message translates to:
  /// **'نعرفك'**
  String get onboardingOpeningWord2;

  /// In English it is the one that grows
  ///
  /// In ar, this message translates to:
  /// **'أكتر'**
  String get onboardingOpeningWord3;

  /// For the screen reader
  ///
  /// In ar, this message translates to:
  /// **'خلّينا نعرفك أكتر'**
  String get onboardingOpeningSentence;

  /// The question of step 1
  ///
  /// In ar, this message translates to:
  /// **'اسمك إيه؟'**
  String get onboardingNameTitle;

  /// No description provided for @onboardingFirstNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'الاسم الأول'**
  String get onboardingFirstNameLabel;

  /// No description provided for @onboardingFamilyNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'اسم العيلة'**
  String get onboardingFamilyNameLabel;

  /// The faint word in the empty line. Hidden from the screen reader
  ///
  /// In ar, this message translates to:
  /// **'اسمك'**
  String get onboardingFirstNameGhost;

  /// Like the one above
  ///
  /// In ar, this message translates to:
  /// **'عيلتك'**
  String get onboardingFamilyNameGhost;

  /// No description provided for @onboardingFirstNameMissing.
  ///
  /// In ar, this message translates to:
  /// **'الاسم الأول ناقص'**
  String get onboardingFirstNameMissing;

  /// No description provided for @onboardingFamilyNameMissing.
  ///
  /// In ar, this message translates to:
  /// **'اسم العيلة ناقص'**
  String get onboardingFamilyNameMissing;

  /// No description provided for @onboardingNameLettersOnly.
  ///
  /// In ar, this message translates to:
  /// **'الاسم حروف بس'**
  String get onboardingNameLettersOnly;

  /// No description provided for @onboardingNameTooLong.
  ///
  /// In ar, this message translates to:
  /// **'أطول اسم 20 حرف'**
  String get onboardingNameTooLong;

  /// In steps 1 and 3
  ///
  /// In ar, this message translates to:
  /// **'نكمّل'**
  String get onboardingMainButton;

  /// No description provided for @onboardingMainButtonDone.
  ///
  /// In ar, this message translates to:
  /// **'اتحفظ'**
  String get onboardingMainButtonDone;

  /// No description provided for @onboardingNotYourAccount.
  ///
  /// In ar, this message translates to:
  /// **'مش حسابك؟'**
  String get onboardingNotYourAccount;

  /// No description provided for @onboardingSignOutLink.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج'**
  String get onboardingSignOutLink;

  /// The question of step 2
  ///
  /// In ar, this message translates to:
  /// **'نكلّمك إزاي؟'**
  String get onboardingGenderTitle;

  /// No description provided for @onboardingGenderMale.
  ///
  /// In ar, this message translates to:
  /// **'ذكر'**
  String get onboardingGenderMale;

  /// No description provided for @onboardingGenderFemale.
  ///
  /// In ar, this message translates to:
  /// **'أنثى'**
  String get onboardingGenderFemale;

  /// The question of step 3
  ///
  /// In ar, this message translates to:
  /// **'عيد ميلادك إمتى؟'**
  String get onboardingBirthTitle;

  /// No description provided for @onboardingBirthDay.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get onboardingBirthDay;

  /// No description provided for @onboardingBirthMonth.
  ///
  /// In ar, this message translates to:
  /// **'الشهر'**
  String get onboardingBirthMonth;

  /// No description provided for @onboardingBirthYear.
  ///
  /// In ar, this message translates to:
  /// **'السنة'**
  String get onboardingBirthYear;

  /// Weight 500, followed by birthWhy
  ///
  /// In ar, this message translates to:
  /// **'اختياري.'**
  String get onboardingBirthOptional;

  /// No description provided for @onboardingBirthWhy.
  ///
  /// In ar, this message translates to:
  /// **'عشان نحتفل بعيد ميلادك'**
  String get onboardingBirthWhy;

  /// For the screen reader
  ///
  /// In ar, this message translates to:
  /// **'مسح التاريخ'**
  String get onboardingBirthClear;

  /// No description provided for @onboardingBirthYearMissing.
  ///
  /// In ar, this message translates to:
  /// **'السنة ناقصة'**
  String get onboardingBirthYearMissing;

  /// No description provided for @onboardingBirthNotComplete.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ مش كامل'**
  String get onboardingBirthNotComplete;

  /// No description provided for @onboardingBirthNotRight.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ مش مظبوط'**
  String get onboardingBirthNotRight;

  /// No description provided for @onboardingBirthYearDigits.
  ///
  /// In ar, this message translates to:
  /// **'السنة 4 أرقام، زي 1998'**
  String get onboardingBirthYearDigits;

  /// No description provided for @onboardingBirthNoSuchDay.
  ///
  /// In ar, this message translates to:
  /// **'{month} مفيهوش يوم {day}'**
  String onboardingBirthNoSuchDay(String month, String day);

  /// 29 February only
  ///
  /// In ar, this message translates to:
  /// **'{month} {year} مفيهوش يوم {day}'**
  String onboardingBirthNoSuchDayInYear(String month, String year, String day);

  /// Followed by the first name as a big word
  ///
  /// In ar, this message translates to:
  /// **'اتشرفنا يا'**
  String get onboardingGreeting;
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
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'ar':
      {
        switch (locale.scriptCode) {
          case 'Femn':
            return NamaaStringsArFemn();
          case 'Masc':
            return NamaaStringsArMasc();
        }
        break;
      }
  }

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
