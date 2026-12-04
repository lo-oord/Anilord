// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'Anilord';

  @override
  String get latestTab => 'الأحدث';

  @override
  String get exploreTab => 'استكشف';

  @override
  String get libraryTab => 'مكتبتي';

  @override
  String get settingsTab => 'الإعدادات';

  @override
  String get errorNetwork =>
      'تعذر الاتصال بالشبكة. تحقق من اتصالك وحاول مجددًا.';

  @override
  String get errorNotFound => 'هذا المحتوى غير متوفر حاليًا.';

  @override
  String get errorNoServers => 'لا تتوفر سيرفرات لهذه الحلقة حاليًا.';

  @override
  String get errorUnexpected => 'حدث خطأ غير متوقع. حاول مجددًا.';

  @override
  String get signInTitle => 'تسجيل الدخول';

  @override
  String get registerTitle => 'إنشاء حساب';

  @override
  String get forgotTitle => 'استعادة كلمة المرور';

  @override
  String get labelEmail => 'البريد الإلكتروني';

  @override
  String get labelPassword => 'كلمة المرور';

  @override
  String get labelDisplayName => 'الاسم الظاهر';

  @override
  String get labelUsername => 'اسم المستخدم';

  @override
  String get labelConfirmPassword => 'تأكيد كلمة المرور';

  @override
  String get forgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get signInAction => 'دخول';

  @override
  String get registerAction => 'إنشاء الحساب';

  @override
  String get orDivider => 'أو';

  @override
  String get continueWithGoogle => 'المتابعة باستخدام Google';

  @override
  String get continueAsGuest => 'المتابعة كضيف';

  @override
  String get noAccountPrompt => 'ليس لديك حساب؟ ';

  @override
  String get noAccountAction => 'إنشاء حساب';

  @override
  String get haveAccountPrompt => 'لديك حساب؟ ';

  @override
  String get haveAccountAction => 'تسجيل الدخول';

  @override
  String get sendResetAction => 'إرسال رابط الاستعادة';

  @override
  String get resetSent => 'أرسلنا رابط الاستعادة إلى بريدك.';

  @override
  String get backToSignIn => 'العودة لتسجيل الدخول';

  @override
  String get guestName => 'ضيف';

  @override
  String get passwordVisibility => 'إظهار كلمة المرور أو إخفاؤها';

  @override
  String get authBack => 'رجوع';

  @override
  String get authEmailRequired => 'أدخل بريدك الإلكتروني.';

  @override
  String get authEmailInvalid => 'صيغة البريد الإلكتروني غير صحيحة.';

  @override
  String get authPasswordRequired => 'أدخل كلمة المرور.';

  @override
  String get authPasswordTooShort =>
      'كلمة المرور قصيرة جدًا: ٦ أحرف على الأقل.';

  @override
  String get authDisplayNameRequired => 'أدخل اسمًا ظاهرًا.';

  @override
  String get authUsernameRequired => 'أدخل اسم المستخدم.';

  @override
  String get authUsernameInvalid =>
      '٣–٢٠ حرفًا: أحرف صغيرة وأرقام ونقطة وشرطة سفلية.';

  @override
  String get authPasswordMismatch => 'كلمتا المرور غير متطابقتين.';

  @override
  String get authErrorInvalidCredentials =>
      'البريد الإلكتروني أو كلمة المرور غير صحيحة.';

  @override
  String get authErrorEmailInUse => 'هذا البريد الإلكتروني مسجل بالفعل.';

  @override
  String get authErrorUsernameTaken => 'اسم المستخدم هذا محجوز.';

  @override
  String get authErrorWeakPassword => 'اختر كلمة مرور أقوى: ٦ أحرف على الأقل.';

  @override
  String get authErrorNetwork => 'تعذر الاتصال. تحقق من اتصالك وحاول مجددًا.';

  @override
  String get authErrorUserNotFound => 'لا يوجد حساب بهذا البريد الإلكتروني.';

  @override
  String get authErrorUnknown => 'حدث خطأ غير متوقع. حاول مجددًا.';

  @override
  String get latestEpisodesSection => 'أحدث الحلقات';

  @override
  String get heroWatchNow => 'شاهد الآن';

  @override
  String episodeBadge(int number) {
    return 'الحلقة $number';
  }

  @override
  String get statusOngoing => 'مستمر';

  @override
  String get statusCompleted => 'مكتمل';

  @override
  String get statusUpcoming => 'قريباً';

  @override
  String get statusPaused => 'متوقف';

  @override
  String get emptyLatest => 'لا توجد حلقات جديدة الآن.';

  @override
  String get errorLoad => 'تعذر تحميل المحتوى.';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get searchHint => 'ابحث عن أنمي';

  @override
  String get clearSearch => 'مسح البحث';

  @override
  String get openFilters => 'الفلاتر';

  @override
  String filtersActive(int count) {
    return '$count فلاتر نشطة';
  }

  @override
  String get suggestionsTitle => 'مقترحات';

  @override
  String get emptySuggestions => 'لا توجد اقتراحات الآن.';

  @override
  String get emptySearch => 'لا توجد نتائج مطابقة.';

  @override
  String get clearAll => 'مسح الكل';

  @override
  String get filterGenres => 'التصنيفات';

  @override
  String get filterStatus => 'الحالة';

  @override
  String get filterType => 'النوع';

  @override
  String get filterYear => 'سنة الإصدار';

  @override
  String get filterSort => 'الترتيب';

  @override
  String get filterAll => 'الكل';

  @override
  String get typeTv => 'مسلسل';

  @override
  String get typeMovie => 'فيلم';

  @override
  String get typeOva => 'OVA';

  @override
  String get typeOna => 'ONA';

  @override
  String get typeSpecial => 'خاص';

  @override
  String get sortNewest => 'الأحدث';

  @override
  String get sortTopRated => 'الأعلى تقييماً';

  @override
  String get sortAlphabetical => 'أبجدياً';

  @override
  String get filtersReset => 'إعادة تعيين';

  @override
  String get filtersApply => 'تطبيق';

  @override
  String get backLabel => 'رجوع';

  @override
  String get shareAction => 'مشاركة';

  @override
  String shareText(String title) {
    return 'شاهد $title على Anilord';
  }

  @override
  String get watchNow => 'شاهد الآن';

  @override
  String continueWatching(int number) {
    return 'تابع الحلقة $number';
  }

  @override
  String episodeCountLabel(int count) {
    return '$count حلقة';
  }

  @override
  String episodesTitle(int count) {
    return 'الحلقات ($count)';
  }

  @override
  String get episodeSort => 'ترتيب الحلقات';

  @override
  String get infoStudio => 'الاستوديو';

  @override
  String get infoSeason => 'الموسم';

  @override
  String get infoEpisodeDuration => 'مدة الحلقة';

  @override
  String durationMinutes(int minutes) {
    return '$minutes د';
  }

  @override
  String get showMore => 'عرض المزيد';

  @override
  String get showLess => 'عرض أقل';

  @override
  String get markWatched => 'تعليم كمُشاهدة';

  @override
  String get markUnwatched => 'تعليم كغير مُشاهدة';

  @override
  String get relatedTitle => 'قد يعجبك أيضاً';

  @override
  String get sectionWatching => 'أُشاهده';

  @override
  String get sectionLater => 'لاحقاً';

  @override
  String get sectionCompleted => 'مكتمل';

  @override
  String get sectionSoon => 'سأشاهده قريباً';

  @override
  String emptySection(String section) {
    return 'لا توجد أعمال في $section';
  }

  @override
  String lastWatchedEpisode(int number) {
    return 'آخر مشاهدة: الحلقة $number';
  }

  @override
  String get librarySheetTitle => 'إضافة إلى المكتبة';

  @override
  String get removeFromLibrary => 'إزالة من المكتبة';

  @override
  String libraryAddedTo(String section) {
    return 'أُضيف إلى $section';
  }

  @override
  String get libraryRemoved => 'أُزيل من المكتبة';

  @override
  String get undo => 'تراجع';

  @override
  String get playbackFailed => 'تعذّر تشغيل هذه الحلقة';

  @override
  String get play => 'تشغيل';

  @override
  String get cancel => 'إلغاء';

  @override
  String get nextEpisodeTitle => 'الحلقة التالية';

  @override
  String get previousEpisode => 'الحلقة السابقة';

  @override
  String get nextEpisode => 'الحلقة التالية';

  @override
  String get skipIntro => 'تخطّي المقدمة';

  @override
  String resumeFrom(Object time) {
    return 'استئناف من $time';
  }

  @override
  String get playFromStart => 'من البداية';

  @override
  String get switchingServer => 'جارٍ التبديل إلى سيرفر آخر';

  @override
  String serverLabel(Object number) {
    return 'سيرفر $number';
  }

  @override
  String get qualityTitle => 'الجودة';

  @override
  String get qualityAuto => 'تلقائي';

  @override
  String get speedTitle => 'السرعة';

  @override
  String get subtitlesTitle => 'الترجمة';

  @override
  String get subtitlesOff => 'إيقاف';

  @override
  String get subtitleSize => 'حجم الترجمة';

  @override
  String get subtitleSizeSmall => 'صغير';

  @override
  String get subtitleSizeMedium => 'متوسط';

  @override
  String get subtitleSizeLarge => 'كبير';

  @override
  String get subtitleColor => 'لون الترجمة';

  @override
  String get subtitleBackground => 'خلفية الترجمة';

  @override
  String get sleepTimerTitle => 'مؤقت النوم';

  @override
  String get sleepOff => 'إيقاف';

  @override
  String sleepMinutes(Object minutes) {
    return 'بعد $minutes دقيقة';
  }

  @override
  String get sleepEndOfEpisode => 'نهاية الحلقة';

  @override
  String get sleepActiveTooltip => 'مؤقت النوم مفعّل';

  @override
  String get lockTooltip => 'قفل الشاشة';

  @override
  String get unlockTooltip => 'فتح الشاشة';

  @override
  String get settingsTooltip => 'الإعدادات';

  @override
  String get serversTooltip => 'السيرفرات';

  @override
  String get pipTooltip => 'صورة داخل صورة';

  @override
  String get aspectTooltip => 'نسبة العرض';

  @override
  String get fitContain => 'ملء الشاشة';

  @override
  String get fitCover => 'تغطية';

  @override
  String get fitStretch => 'تمديد';

  @override
  String seekBackSeconds(Object seconds) {
    return 'رجوع $seconds ثانية';
  }

  @override
  String seekForwardSeconds(Object seconds) {
    return 'تقديم $seconds ثانية';
  }
}
