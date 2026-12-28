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
}
