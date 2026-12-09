import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import 'bindings/app_binding.dart';
import 'controllers/theme_controller.dart';
import 'screens/main_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GetStorage.init();
  Get.put(ThemeController());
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
    return Obx(
      () => GetMaterialApp(
        title: 'VPN',
        debugShowCheckedModeBanner: false,
        initialBinding: AppBinding(),
        theme: _theme(theme.isDark.value),
        home: const MainScreen(),
      ),
    );
  }
}
