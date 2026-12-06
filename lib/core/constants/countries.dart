/// A country offered by the pickers: its code, flag and name in both
/// languages. The list is the 22 Arab countries plus one other option.
class AppCountry {
  const AppCountry(this.code, this.flag, this.arabic, this.english);

  final String code;
  final String flag;
  final String arabic;
  final String english;

  /// The name in the active language.
  String name(bool arabic) => arabic ? this.arabic : english;
}

const List<AppCountry> kAppCountries = <AppCountry>[
  AppCountry('SA', '🇸🇦', 'السعودية', 'Saudi Arabia'),
  AppCountry('AE', '🇦🇪', 'الإمارات', 'United Arab Emirates'),
  AppCountry('EG', '🇪🇬', 'مصر', 'Egypt'),
  AppCountry('KW', '🇰🇼', 'الكويت', 'Kuwait'),
  AppCountry('QA', '🇶🇦', 'قطر', 'Qatar'),
  AppCountry('BH', '🇧🇭', 'البحرين', 'Bahrain'),
  AppCountry('OM', '🇴🇲', 'عُمان', 'Oman'),
  AppCountry('JO', '🇯🇴', 'الأردن', 'Jordan'),
  AppCountry('LB', '🇱🇧', 'لبنان', 'Lebanon'),
  AppCountry('IQ', '🇮🇶', 'العراق', 'Iraq'),
  AppCountry('SY', '🇸🇾', 'سوريا', 'Syria'),
  AppCountry('PS', '🇵🇸', 'فلسطين', 'Palestine'),
  AppCountry('YE', '🇾🇪', 'اليمن', 'Yemen'),
  AppCountry('MA', '🇲🇦', 'المغرب', 'Morocco'),
  AppCountry('DZ', '🇩🇿', 'الجزائر', 'Algeria'),
  AppCountry('TN', '🇹🇳', 'تونس', 'Tunisia'),
  AppCountry('LY', '🇱🇾', 'ليبيا', 'Libya'),
  AppCountry('SD', '🇸🇩', 'السودان', 'Sudan'),
  AppCountry('MR', '🇲🇷', 'موريتانيا', 'Mauritania'),
  AppCountry('SO', '🇸🇴', 'الصومال', 'Somalia'),
  AppCountry('DJ', '🇩🇯', 'جيبوتي', 'Djibouti'),
  AppCountry('KM', '🇰🇲', 'جزر القمر', 'Comoros'),
  AppCountry('OTHER', '🌍', 'دولة أخرى', 'Other'),
];

/// The country with [code], or null for an empty or unknown code.
AppCountry? countryByCode(String? code) {
  if (code == null || code.isEmpty) return null;
  for (final AppCountry country in kAppCountries) {
    if (country.code == code) return country;
  }
  return null;
}
