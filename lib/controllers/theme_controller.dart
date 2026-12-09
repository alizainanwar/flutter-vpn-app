import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

/// Light/dark theme choice, persisted. Dark is the default, matching
/// the reference design.
class ThemeController extends GetxController {
  ThemeController({GetStorage? storage})
      : _storage = storage ?? GetStorage();

  final GetStorage _storage;

  static const String _key = 'is_dark';

  /// Read once at construction so the value exists before any
  /// AppColors getter runs.
  late final RxBool isDark = (_storage.read<bool>(_key) ?? true).obs;

  bool get isDarkMode => isDark.value;

  void setDark(bool value) {
    isDark.value = value;
    _storage.write(_key, value);
  }

  void toggle() => setDark(!isDark.value);
}
