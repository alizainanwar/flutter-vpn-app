import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import 'bindings/app_binding.dart';
import 'controllers/language_controller.dart';
import 'controllers/theme_controller.dart';
import 'screens/main_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GetStorage.init();
  // Favorites live in their own named box — it must be initialized
  // here too. Without this, ServerController reads the box before
  // its file has loaded, sees nothing, and every restart opens
  // with an empty Favorites tab.
  await GetStorage.init('vpn_favorites');
  Get.put(ThemeController());
  Get.put(LanguageController());
  runApp(const VpnApp());
}

class VpnApp extends StatelessWidget {
  const VpnApp({super.key});

  ThemeData _theme(bool dark) {
    final scheme = dark
        ? ColorScheme.dark(
            primary: AppColors.neon,
            surface: AppColors.surface,
          )
        : ColorScheme.light(
            primary: AppColors.neon,
            surface: AppColors.surface,
          );
    return ThemeData(
      brightness: dark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: scheme,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Get.find<ThemeController>();
    final language = Get.find<LanguageController>();
    // Both observables are read here so the whole app rebuilds when
    // the theme or the language changes. MainScreen must NOT be const,
    // or the const subtree would be reused and keep the old theme.
    return Obx(
      () {
        theme.isDark.value;
        language.language.value;
        return GetMaterialApp(
          title: 'VPN',
          debugShowCheckedModeBanner: false,
          initialBinding: AppBinding(),
          theme: _theme(theme.isDark.value),
          home: MainScreen(),
        );
      },
    );
  }
}
