// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'namaa_strings.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class NamaaStringsAr extends NamaaStrings {
  NamaaStringsAr([String locale = 'ar']) : super(locale);

  @override
  String get comma => '، ';

  @override
  String get done => 'تم';

  @override
  String get cancel => 'إلغاء';

  @override
  String get close => 'اقفل';

  @override
  String get clear => 'امسح';

  @override
  String get clearAll => 'مسح الكل';

  @override
  String get back => 'رجوع';

  @override
  String get retry => 'جرّب تاني';

  @override
  String get undo => 'رجّعها';

  @override
  String get loading => 'بيحمّل';

  @override
  String get saving => 'بيحفظ';

  @override
  String get saved => 'اتحفظت';

  @override
  String get editing => 'بيعدّل';

  @override
  String get deleting => 'بيحذف';

  @override
  String get sharing => 'بيشارك';

  @override
  String get searching => 'بيدوّر';

  @override
  String get edit => 'تعديل';

  @override
  String get delete => 'حذف';

  @override
  String get moreActions => 'أوامر';

  @override
  String get showPassword => 'ورّيني كلمة السر';

  @override
  String get hidePassword => 'اخفي كلمة السر';

  @override
  String get today => 'النهارده';

  @override
  String get tomorrow => 'بكرة';

  @override
  String get nextSaturday => 'السبت الجاي';

  @override
  String get inAWeek => 'بعد أسبوع';

  @override
  String get inAMonth => 'بعد شهر';

  @override
  String get previousMonth => 'الشهر اللي فات';

  @override
  String get nextMonth => 'الشهر الجاي';

  @override
  String get previousYear => 'السنة اللي فاتت';

  @override
  String get nextYear => 'السنة الجاية';

  @override
  String get markDone => 'علّم إنها خلصت';

  @override
  String get optional => 'اختياري';

  @override
  String get dateEmpty => 'التاريخ فاضي. اختار اليوم';

  @override
  String get dateUnclear => 'التاريخ مش مفهوم. اكتبه كده: 23/12/2026';

  @override
  String get datePast => 'اليوم ده فات. اختار النهارده أو بعده';

  @override
  String get chooseDate => 'اختار التاريخ';

  @override
  String get chooseTime => 'اختار الوقت';

  @override
  String get now => 'دلوقتي';

  @override
  String get inAnHour => 'بعد ساعة';

  @override
  String get morning => 'صباحًا';

  @override
  String get evening => 'مساءً';

  @override
  String get am => 'ص';

  @override
  String get pm => 'م';

  @override
  String get hour => 'الساعة';

  @override
  String get minute => 'الدقيقة';

  @override
  String get timeUnclear => 'الوقت مش مفهوم. اكتبه كده: 4:52';

  @override
  String get progressDone => 'خلص';

  @override
  String get progressStopped => 'وقف. جرّب تاني';

  @override
  String get appName => 'نماء';

  @override
  String get add => 'ضيف';

  @override
  String get morePlaces => 'أماكن تانية';

  @override
  String get settings => 'الإعدادات';

  @override
  String get openSidebar => 'افتح الشريط';

  @override
  String get foldSidebar => 'اقفل الشريط';

  @override
  String get previousTabs => 'التبويبات اللي قبل';

  @override
  String get nextTabs => 'التبويبات اللي بعد';

  @override
  String get windowMinimize => 'صغّر';

  @override
  String get windowMaximize => 'كبّر';

  @override
  String get windowRestore => 'رجّع الحجم';

  @override
  String get windowClose => 'اقفل';

  @override
  String get pageMissing => 'الصفحة دي مش موجودة';

  @override
  String get pageMissingHint => 'ارجع وكمّل عادي';

  @override
  String get accountFailed => 'حسابك مفتحش';

  @override
  String get accountFailedHint => 'بياناتك لسه موجودة على الجهاز';

  @override
  String newItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count حاجة جديدة',
      few: '$count حاجات جديدة',
      two: 'حاجتين جداد',
      one: 'حاجة جديدة',
    );
    return '$_temp0';
  }

  @override
  String get welcomePlantTitle => 'أهلًا بيك في نماء';

  @override
  String get welcomePlantText => 'كل حاجة في يومك جوه تطبيق واحد.';

  @override
  String get welcomePiecesTitle => 'بدل تطبيق لكل حاجة';

  @override
  String get welcomePiecesText => 'مهامك وعبادتك وفلوسك وتمرينك، وأكتر.';

  @override
  String get welcomeChooseTitle => 'اختار اللي تحتاجه بس';

  @override
  String get welcomeChooseText => 'والباقي موجود لما تحتاجه.';

  @override
  String get welcomeFriendsTitle => 'لوحدك أو مع أصحابك';

  @override
  String get welcomeFriendsText => 'شاركهم في مشروع أو سابقهم لهدف.';

  @override
  String get welcomeOfflineTitle => 'مفيش نت؟ كمّل عادي';

  @override
  String get welcomeOfflineText => 'شغلك محفوظ على جهازك.';

  @override
  String get welcomeEndTitle => 'حياتك كلها في مكان واحد';

  @override
  String get welcomeEndText => 'ابدأ النهاردة، ودير حياتك بدوسة.';

  @override
  String get welcomePiecesDone => 'كده يومك كله قدامك.';

  @override
  String welcomeChoosePicked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count حاجات؟ ينفع.',
      two: 'حاجتين بس؟ ينفع.',
      one: 'حاجة واحدة بس؟ ينفع.',
    );
    return '$_temp0';
  }

  @override
  String get welcomeChoosePickedAll => 'كله مع بعض؟ ينفع.';

  @override
  String get welcomeRaceWonAlone => 'وصلت لوحدك. عاش!';

  @override
  String get welcomeRaceWonFirst => 'وصلت الأول. عاش!';

  @override
  String get welcomeRaceLostSara => 'سارة سبقتك المرة دي. تجرّب تاني؟';

  @override
  String get welcomeRaceLostMarwan => 'مروان سبقك المرة دي. تجرّب تاني؟';

  @override
  String get welcomeRaceLostLaila => 'ليلى سبقتك المرة دي. تجرّب تاني؟';

  @override
  String get welcomeOfflineBack =>
      'النت رجع، وشغلك بقى على الموبايل والكمبيوتر.';

  @override
  String get welcomePieceTasks => 'مهام';

  @override
  String get welcomePieceWorship => 'عبادة';

  @override
  String get welcomePieceMoney => 'فلوس';

  @override
  String get welcomePieceTraining => 'تمرين';

  @override
  String get welcomePieceDates => 'مواعيد';

  @override
  String get welcomePieceProjects => 'مشاريع';

  @override
  String get welcomePieceReading => 'قراءة';

  @override
  String get welcomePieceHabits => 'عادات';

  @override
  String get welcomeSharedProject => 'مشروع مشترك';

  @override
  String get welcomeRaceToGoal => 'سباق لهدف';

  @override
  String get welcomeMe => 'أنا';

  @override
  String get welcomeFriendSara => 'سارة';

  @override
  String get welcomeFriendSaraInitial => 'س';

  @override
  String get welcomeFriendMarwan => 'مروان';

  @override
  String get welcomeFriendMarwanInitial => 'م';

  @override
  String get welcomeFriendLaila => 'ليلى';

  @override
  String get welcomeFriendLailaInitial => 'ل';

  @override
  String get welcomeOffline => 'مفيش نت';

  @override
  String get welcomeOnline => 'النت رجع';

  @override
  String get welcomeHintPhonePlant => 'المس النبتة';

  @override
  String get welcomeHintPhonePieces => 'مرّر صباعك على القطع';

  @override
  String get welcomeHintPhonePiecesShake => 'أو رجّ الموبايل وهتتجمع كلها';

  @override
  String get welcomeHintPhoneChoose => 'دوس على اللي يهمك';

  @override
  String get welcomeHintPhoneChooseShake => 'أو رجّ الموبايل وإحنا نختار لك';

  @override
  String get welcomeHintPhoneFriends => 'اختار صاحب تسابقه';

  @override
  String get welcomeHintPhoneRace => 'دوس بسرعة عشان تجري';

  @override
  String get welcomeHintPhoneRaceShake => 'أو رجّ الموبايل، كل رجّة بخطوة';

  @override
  String get welcomeHintPhoneTick => 'علّم على أي مهمة';

  @override
  String get welcomeHintPhoneInternet => 'دوس على علامة النت';

  @override
  String get welcomeHintDesktopPlant => 'قرّب من النبتة ودوس عليها';

  @override
  String get welcomeHintDesktopPlantSpace => 'تهزها';

  @override
  String get welcomeHintDesktopPieces => 'اسحب أي قطعة لمكانها';

  @override
  String get welcomeHintDesktopPiecesSpace => 'تجمعها كلها';

  @override
  String get welcomeHintDesktopChoose => 'دوس على اللي يهمك أو اكتب رقمه';

  @override
  String get welcomeHintDesktopChooseSpace => 'تختار لك';

  @override
  String get welcomeHintDesktopFriends => 'اختار صاحب تسابقه أو اكتب رقمه';

  @override
  String get welcomeHintDesktopRace => 'دوس بسرعة عشان تجري';

  @override
  String get welcomeHintDesktopRaceSpace => 'كل دوسة بخطوة';

  @override
  String get welcomeHintDesktopTick => 'علّم على أي مهمة';

  @override
  String get welcomeHintDesktopInternet => 'دوس على علامة النت';

  @override
  String get welcomeHintDesktopInternetSpace => 'ترجّع النت';

  @override
  String get welcomeKeySpace => 'مسافة';

  @override
  String get welcomeKeyEnter => 'Enter';

  @override
  String get welcomeContinue => 'كمّل';

  @override
  String get welcomeStart => 'ابدأ';

  @override
  String get welcomeLanguageSwitch => 'English';

  @override
  String get welcomeInternetLabel => 'النت';

  @override
  String get accountCreateTitle => 'اعمل حسابك';

  @override
  String get accountCreateText => 'عشان حاجتك تفضل معاك على كل أجهزتك.';

  @override
  String get accountEmail => 'الإيميل';

  @override
  String get accountPassword => 'كلمة السر';

  @override
  String get accountEmailHint => 'name@mail.com';

  @override
  String get passwordRuleLength => '8 حروف أو أكتر';

  @override
  String get passwordRuleNumber => 'رقم';

  @override
  String get passwordRuleSymbol => 'رمز زي #';

  @override
  String passwordRuleMet(String rule) {
    return '$rule، تمام';
  }

  @override
  String passwordRuleNotMet(String rule) {
    return '$rule، لسه';
  }

  @override
  String passwordRuleMissing(String rule) {
    return '$rule، ناقص';
  }

  @override
  String get accountCreateButton => 'اعمل حساب';

  @override
  String get accountCreateBusy => 'بيعمل الحساب';

  @override
  String get accountOr => 'أو';

  @override
  String get accountOrWith => 'أو كمّل بحساب';

  @override
  String get accountGoogle => 'كمّل بجوجل';

  @override
  String get accountApple => 'كمّل بآبل';

  @override
  String get accountHaveOne => 'عندك حساب؟';

  @override
  String get accountGoSignIn => 'ادخل';

  @override
  String get accountTermsStart => 'لما تكمّل، إنت موافق على';

  @override
  String get accountTerms => 'الشروط';

  @override
  String get accountTermsAnd => 'و';

  @override
  String get accountPrivacy => 'سياسة الخصوصية';

  @override
  String get accountEmailWrongForm => 'الإيميل مش مكتوب صح. راجعه.';

  @override
  String get accountEmailTaken => 'الإيميل ده ليه حساب.';

  @override
  String get accountEmailTakenGo => 'ادخل بيه';

  @override
  String get accountPasswordLeaked =>
      'كلمة السر دي اتسربت قبل كده. اختار غيرها.';

  @override
  String get accountPasswordLong => 'كلمة السر طويلة. قصّرها شوية.';

  @override
  String get commonOffline =>
      'مفيش نت. اللي كتبته لسه موجود، جرّب تاني لما يرجع.';

  @override
  String get commonTooMany => 'جرّبت كتير. استنى شوية وجرّب تاني.';

  @override
  String get commonUnexpected => 'حصلت مشكلة. جرّب تاني.';

  @override
  String get codeTitle => 'اكتب الكود';

  @override
  String get codeTextCreate => 'بعتنا كود من 6 أرقام على';

  @override
  String get codeChangeEmail => 'غيّره';

  @override
  String get codeChecking => 'بنتأكد من الكود';

  @override
  String get codeWrong => 'الكود غلط. راجعه واكتبه تاني.';

  @override
  String get codeExpired => 'الكود ده انتهى. اطلب كود جديد.';

  @override
  String get codeNewSent => 'بعتنا كود جديد.';

  @override
  String get codeResendIn => 'ما وصلش؟ كود جديد بعد';

  @override
  String get codeResend => 'ابعت كود جديد';

  @override
  String get codeLabel => 'الكود';

  @override
  String get signInTitle => 'ادخل على حسابك';

  @override
  String get signInText => 'حاجتك زي ما سبتها.';

  @override
  String get signInSafety =>
      'خرجت من حسابك للأمان. لو كلمة السر اتغيرت، ادخل بالجديدة.';

  @override
  String get signInButton => 'ادخل';

  @override
  String get signInBusy => 'بيدخل';

  @override
  String get signInPasswordEmpty => 'اكتب كلمة السر.';

  @override
  String get signInWrong =>
      'الإيميل أو كلمة السر غلط. لو دخلت قبل كده بجوجل، كمّل بيه.';

  @override
  String get signInForgot => 'نسيت كلمة السر؟';

  @override
  String get signInNoAccount => 'ما عندكش حساب؟';

  @override
  String get signInGoCreate => 'اعمل حساب';

  @override
  String get codeTextConfirm => 'لازم تأكد الإيميل الأول. بعتنا كود جديد على';

  @override
  String get codeTextForgot => 'لو الإيميل ده ليه حساب، هيوصلك كود.';

  @override
  String get googleTitle => 'كمّل في المتصفح';

  @override
  String get googleText =>
      'فتحنا لك صفحة الدخول. لما تخلّص، نماء هيكمّل لوحده.';

  @override
  String get googleAgain => 'افتح المتصفح تاني';

  @override
  String get googleCancel => 'إلغاء';

  @override
  String get googleDoneTitle => 'ارجع لنماء';

  @override
  String get googleDoneText => 'تقدر تقفل الصفحة دي.';

  @override
  String get forgotTitle => 'نسيت كلمة السر؟';

  @override
  String get forgotText => 'اكتب إيميلك، ونبعت لك كود.';

  @override
  String get forgotButton => 'ابعت الكود';

  @override
  String get forgotBusy => 'بيبعت';

  @override
  String get forgotRemembered => 'افتكرتها؟';

  @override
  String get newPasswordTitle => 'اختار كلمة سر جديدة';

  @override
  String get newPasswordText => 'هتخرج من حسابك على كل الأجهزة التانية.';

  @override
  String get newPasswordButton => 'احفظ وادخل';

  @override
  String get newPasswordBusy => 'بيحفظ';

  @override
  String get readyTitle => 'بنجهّز حسابك';

  @override
  String get readyText => 'بتحصل أول مرة بس على الجهاز ده.';

  @override
  String get readyOfflineTitle => 'مفيش نت';

  @override
  String get readyOfflineText => 'بياناتك محفوظة، وهنكمّل أول ما النت يرجع.';

  @override
  String get readyOfflineTry => 'جرّب دلوقتي';

  @override
  String get readyFailedTitle => 'حصلت مشكلة';

  @override
  String get readyFailedText => 'بياناتك محفوظة. جرّب تاني.';

  @override
  String get readyFailedTry => 'جرّب تاني';

  @override
  String get signOutButton => 'اخرج';

  @override
  String get signOutTitle => 'تخرج من حسابك؟';

  @override
  String get signOutSaved => 'حاجتك محفوظة على حسابك، وهتلاقيها لما ترجع.';

  @override
  String get signOutStay => 'خليني';

  @override
  String get signOutBusy => 'بيخرج';

  @override
  String get signOutAllSaved => 'كله اتحفظ.';

  @override
  String signOutSavesFirst(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'فيه $count حاجة لسه ما اتحفظتش. هنحفظها على حسابك الأول، وبعدها تخرج.',
      many:
          'فيه $count حاجة لسه ما اتحفظتش. هنحفظها على حسابك الأول، وبعدها تخرج.',
      few:
          'فيه $count حاجات لسه ما اتحفظتش. هنحفظها على حسابك الأول، وبعدها تخرج.',
      two: 'فيه حاجتين لسه ما اتحفظوش. هنحفظهم على حسابك الأول، وبعدها تخرج.',
      one: 'فيه حاجة واحدة لسه ما اتحفظتش. هنحفظها على حسابك الأول، وبعدها تخرج.',
    );
    return '$_temp0';
  }

  @override
  String signOutSaving(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بنحفظ $count حاجة',
      many: 'بنحفظ $count حاجة',
      few: 'بنحفظ $count حاجات',
      two: 'بنحفظ حاجتين',
      one: 'بنحفظ آخر حاجة',
    );
    return '$_temp0';
  }

  @override
  String get signOutSavingOnly => 'بنحفظها';

  @override
  String signOutOffline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'فيه $count حاجة لسه ما اتحفظتش على حسابك. هتفضل على الجهاز ده لحد ما تدخل تاني منه.',
      many:
          'فيه $count حاجة لسه ما اتحفظتش على حسابك. هتفضل على الجهاز ده لحد ما تدخل تاني منه.',
      few:
          'فيه $count حاجات لسه ما اتحفظتش على حسابك. هتفضل على الجهاز ده لحد ما تدخل تاني منه.',
      two: 'فيه حاجتين لسه ما اتحفظوش على حسابك. هيفضلوا على الجهاز ده لحد ما تدخل تاني منه.',
      one: 'فيه حاجة واحدة لسه ما اتحفظتش على حسابك. هتفضل على الجهاز ده لحد ما تدخل تاني منه.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingOpeningWord1 => 'خلّينا';

  @override
  String get onboardingOpeningWord2 => 'نعرفك';

  @override
  String get onboardingOpeningWord3 => 'أكتر';

  @override
  String get onboardingOpeningSentence => 'خلّينا نعرفك أكتر';

  @override
  String get onboardingNameTitle => 'اسمك إيه؟';

  @override
  String get onboardingFirstNameLabel => 'الاسم الأول';

  @override
  String get onboardingFamilyNameLabel => 'اسم العيلة';

  @override
  String get onboardingFirstNameGhost => 'اسمك';

  @override
  String get onboardingFamilyNameGhost => 'عيلتك';

  @override
  String get onboardingFirstNameMissing => 'الاسم الأول ناقص';

  @override
  String get onboardingFamilyNameMissing => 'اسم العيلة ناقص';

  @override
  String get onboardingNameLettersOnly => 'الاسم حروف بس';

  @override
  String get onboardingNameTooLong => 'أطول اسم 20 حرف';

  @override
  String get onboardingMainButton => 'نكمّل';

  @override
  String get onboardingMainButtonDone => 'اتحفظ';

  @override
  String get onboardingNotYourAccount => 'مش حسابك؟';

  @override
  String get onboardingSignOutLink => 'تسجيل الخروج';

  @override
  String get onboardingGenderTitle => 'نكلّمك إزاي؟';

  @override
  String get onboardingGenderMale => 'ذكر';

  @override
  String get onboardingGenderFemale => 'أنثى';

  @override
  String get onboardingBirthTitle => 'عيد ميلادك إمتى؟';

  @override
  String get onboardingBirthDay => 'اليوم';

  @override
  String get onboardingBirthMonth => 'الشهر';

  @override
  String get onboardingBirthYear => 'السنة';

  @override
  String get onboardingBirthOptional => 'اختياري.';

  @override
  String get onboardingBirthWhy => 'عشان نحتفل بعيد ميلادك';

  @override
  String get onboardingBirthClear => 'مسح التاريخ';

  @override
  String get onboardingBirthYearMissing => 'السنة ناقصة';

  @override
  String get onboardingBirthNotComplete => 'التاريخ مش كامل';

  @override
  String get onboardingBirthNotRight => 'التاريخ مش مظبوط';

  @override
  String get onboardingBirthYearDigits => 'السنة 4 أرقام، زي 1998';

  @override
  String onboardingBirthNoSuchDay(String month, String day) {
    return '$month مفيهوش يوم $day';
  }

  @override
  String onboardingBirthNoSuchDayInYear(String month, String year, String day) {
    return '$month $year مفيهوش يوم $day';
  }

  @override
  String get onboardingGreeting => 'اتشرفنا يا';
}

/// The translations for Arabic (`ar_Femn`).
class NamaaStringsArFemn extends NamaaStringsAr {
  NamaaStringsArFemn() : super('ar_Femn');

  @override
  String get close => 'اقفلي';

  @override
  String get clear => 'امسحي';

  @override
  String get retry => 'جرّبي تاني';

  @override
  String get undo => 'رجّعيها';

  @override
  String get markDone => 'علّمي إنها خلصت';

  @override
  String get dateEmpty => 'التاريخ فاضي. اختاري اليوم';

  @override
  String get dateUnclear => 'التاريخ مش مفهوم. اكتبيه كده: 23/12/2026';

  @override
  String get datePast => 'اليوم ده فات. اختاري النهارده أو بعده';

  @override
  String get chooseDate => 'اختاري التاريخ';

  @override
  String get chooseTime => 'اختاري الوقت';

  @override
  String get timeUnclear => 'الوقت مش مفهوم. اكتبيه كده: 4:52';

  @override
  String get progressStopped => 'وقف. جرّبي تاني';

  @override
  String get add => 'ضيفي';

  @override
  String get openSidebar => 'افتحي الشريط';

  @override
  String get foldSidebar => 'اقفلي الشريط';

  @override
  String get windowMinimize => 'صغّري';

  @override
  String get windowMaximize => 'كبّري';

  @override
  String get windowRestore => 'رجّعي الحجم';

  @override
  String get windowClose => 'اقفلي';

  @override
  String get pageMissingHint => 'ارجعي وكمّلي عادي';

  @override
  String get commonUnexpected => 'حصلت مشكلة. جرّبي تاني.';

  @override
  String get signOutButton => 'اخرجي';

  @override
  String get signOutTitle => 'تخرجي من حسابك؟';

  @override
  String get signOutSaved => 'حاجتك محفوظة على حسابك، وهتلاقيها لما ترجعي.';

  @override
  String signOutSavesFirst(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'فيه $count حاجة لسه ما اتحفظتش. هنحفظها على حسابك الأول، وبعدها تخرجي.',
      many:
          'فيه $count حاجة لسه ما اتحفظتش. هنحفظها على حسابك الأول، وبعدها تخرجي.',
      few:
          'فيه $count حاجات لسه ما اتحفظتش. هنحفظها على حسابك الأول، وبعدها تخرجي.',
      two: 'فيه حاجتين لسه ما اتحفظوش. هنحفظهم على حسابك الأول، وبعدها تخرجي.',
      one: 'فيه حاجة واحدة لسه ما اتحفظتش. هنحفظها على حسابك الأول، وبعدها تخرجي.',
    );
    return '$_temp0';
  }

  @override
  String signOutOffline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'فيه $count حاجة لسه ما اتحفظتش على حسابك. هتفضل على الجهاز ده لحد ما تدخلي تاني منه.',
      many:
          'فيه $count حاجة لسه ما اتحفظتش على حسابك. هتفضل على الجهاز ده لحد ما تدخلي تاني منه.',
      few:
          'فيه $count حاجات لسه ما اتحفظتش على حسابك. هتفضل على الجهاز ده لحد ما تدخلي تاني منه.',
      two: 'فيه حاجتين لسه ما اتحفظوش على حسابك. هيفضلوا على الجهاز ده لحد ما تدخلي تاني منه.',
      one: 'فيه حاجة واحدة لسه ما اتحفظتش على حسابك. هتفضل على الجهاز ده لحد ما تدخلي تاني منه.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingFirstNameMissing => 'اكتبي اسمك الأول';

  @override
  String get onboardingFamilyNameMissing => 'اكتبي اسم العيلة';

  @override
  String get onboardingMainButton => 'كمّلي';

  @override
  String get onboardingBirthWhy => 'عشان نقولك كل سنة وإنتي طيبة';

  @override
  String get onboardingBirthYearMissing => 'اكتبي السنة كمان';
}

/// The translations for Arabic (`ar_Masc`).
class NamaaStringsArMasc extends NamaaStringsAr {
  NamaaStringsArMasc() : super('ar_Masc');

  @override
  String get onboardingFirstNameMissing => 'اكتب اسمك الأول';

  @override
  String get onboardingFamilyNameMissing => 'اكتب اسم العيلة';

  @override
  String get onboardingMainButton => 'كمّل';

  @override
  String get onboardingBirthWhy => 'عشان نقولك كل سنة وإنت طيب';

  @override
  String get onboardingBirthYearMissing => 'اكتب السنة كمان';
}
