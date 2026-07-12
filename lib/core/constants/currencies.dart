/// A single selectable currency: its ISO-4217 code plus a localized name.
class CurrencyOption {
  final String code;
  final String nameEn;
  final String nameAr;

  const CurrencyOption(this.code, this.nameEn, this.nameAr);

  /// The name for [languageCode] ('ar' → Arabic, otherwise English).
  String name(String languageCode) => languageCode == 'ar' ? nameAr : nameEn;
}

/// Curated ISO-4217 list the user can pick a default currency from. Must stay
/// in sync with the backend allow-list (`app/services/currencies.ts`).
/// `MoneyFormatter` already knows each of these currencies' exponent, so adding
/// one here needs no other change.
const List<CurrencyOption> kCurrencies = [
  CurrencyOption('USD', 'US Dollar', 'دولار أمريكي'),
  CurrencyOption('EUR', 'Euro', 'يورو'),
  CurrencyOption('GBP', 'British Pound', 'جنيه إسترليني'),
  CurrencyOption('SAR', 'Saudi Riyal', 'ريال سعودي'),
  CurrencyOption('AED', 'UAE Dirham', 'درهم إماراتي'),
  CurrencyOption('QAR', 'Qatari Riyal', 'ريال قطري'),
  CurrencyOption('KWD', 'Kuwaiti Dinar', 'دينار كويتي'),
  CurrencyOption('BHD', 'Bahraini Dinar', 'دينار بحريني'),
  CurrencyOption('OMR', 'Omani Rial', 'ريال عُماني'),
  CurrencyOption('JOD', 'Jordanian Dinar', 'دينار أردني'),
  CurrencyOption('EGP', 'Egyptian Pound', 'جنيه مصري'),
  CurrencyOption('IQD', 'Iraqi Dinar', 'دينار عراقي'),
  CurrencyOption('LYD', 'Libyan Dinar', 'دينار ليبي'),
  CurrencyOption('TND', 'Tunisian Dinar', 'دينار تونسي'),
  CurrencyOption('TRY', 'Turkish Lira', 'ليرة تركية'),
  CurrencyOption('LBP', 'Lebanese Pound', 'ليرة لبنانية'),
  CurrencyOption('SYP', 'Syrian Pound', 'ليرة سورية'),
  CurrencyOption('YER', 'Yemeni Rial', 'ريال يمني'),
  CurrencyOption('MAD', 'Moroccan Dirham', 'درهم مغربي'),
  CurrencyOption('DZD', 'Algerian Dinar', 'دينار جزائري'),
  CurrencyOption('SDG', 'Sudanese Pound', 'جنيه سوداني'),
  CurrencyOption('PKR', 'Pakistani Rupee', 'روبية باكستانية'),
  CurrencyOption('INR', 'Indian Rupee', 'روبية هندية'),
  CurrencyOption('JPY', 'Japanese Yen', 'ين ياباني'),
  CurrencyOption('CNY', 'Chinese Yuan', 'يوان صيني'),
  CurrencyOption('CAD', 'Canadian Dollar', 'دولار كندي'),
  CurrencyOption('AUD', 'Australian Dollar', 'دولار أسترالي'),
  CurrencyOption('CHF', 'Swiss Franc', 'فرنك سويسري'),
];

/// The localized name for [code], or the raw code if it's not in [kCurrencies].
String currencyName(String code, String languageCode) {
  final upper = code.toUpperCase();
  for (final c in kCurrencies) {
    if (c.code == upper) return c.name(languageCode);
  }
  return upper;
}
