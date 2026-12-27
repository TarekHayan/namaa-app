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
}
