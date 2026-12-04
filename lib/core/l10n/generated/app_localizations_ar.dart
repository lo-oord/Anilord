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
}
