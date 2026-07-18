import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import '../translations/app_translations.dart';
import '../main.dart';

class LanguageProvider extends ChangeNotifier {
  Locale _locale = const Locale('en', 'US');
  Map<String, String> _strings = AppTranslations.of('en_US');

  Locale get locale => _locale;

  String tr(String key) => _strings[key] ?? key;

  Future<void> loadSavedLanguage() async {
    final box = Hive.box('settingsBox');
    final lang = box.get('language_code', defaultValue: 'en');
    final country = box.get('country_code', defaultValue: 'US');
    _locale = Locale(lang, country);
    _strings = AppTranslations.of('${lang}_$country');
    notifyListeners();
  }

  Future<void> changeLanguage(String langCode, String countryCode) async {
    _locale = Locale(langCode, countryCode);
    _strings = AppTranslations.of('${langCode}_$countryCode');
    final box = Hive.box('settingsBox');
    await box.put('language_code', langCode);
    await box.put('country_code', countryCode);
    notifyListeners();
  }
}

// ✅ இந்த extension add பண்ணா எங்கயும் 'key'.tr use பண்ணலாம்
extension StringTranslation on String {
  String get tr {
    final context = navigatorKey.currentContext;
    if (context == null) return this;
    return context.read<LanguageProvider>().tr(this);
  }
}