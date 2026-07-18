import 'en.dart';
import 'ta.dart';

class AppTranslations {
  static Map<String, String> of(String locale) {
    switch (locale) {
      case 'ta_IN':
        return taIN;
      case 'en_US':
      default:
        return enUS;
    }
  }
}