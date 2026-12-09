import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

/// App language choice, persisted. English is the default.
/// Same pattern as ThemeController — no flutter_localizations/ARB,
/// the strings live in AppStrings.
class LanguageController extends GetxController {
  LanguageController({GetStorage? storage})
      : _storage = storage ?? GetStorage();

  final GetStorage _storage;

  static const String _key = 'language';

  static const String english = 'en';
  static const String urdu = 'ur';

  /// Read once at construction so the value exists before any
  /// AppStrings getter runs.
  late final RxString language =
      (_storage.read<String>(_key) ?? english).obs;

  bool get isUrdu => language.value == urdu;

  void setLanguage(String code) {
    if (code != english && code != urdu) return;
    language.value = code;
    _storage.write(_key, code);
  }
}
