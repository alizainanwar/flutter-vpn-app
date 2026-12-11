import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vpn_app/controllers/language_controller.dart';
import 'package:vpn_app/controllers/nav_controller.dart';
import 'package:vpn_app/controllers/server_controller.dart';
import 'package:vpn_app/controllers/settings_controller.dart';
import 'package:vpn_app/controllers/theme_controller.dart';
import 'package:vpn_app/main.dart';
import 'package:vpn_app/services/country_cache_store.dart';
import 'package:vpn_app/services/favorites_store.dart';
import 'package:vpn_app/services/vpngate_service.dart';

import 'vpngate_parse_test.dart';

void main() {
  // GetStorage needs a documents dir; path_provider has no test
  // implementation, so point it at a temp dir.
  setUpAll(() async {
    final tempDir = await Directory.systemTemp.createTemp('vpn_lang_test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall call) async {
        if (call.method == 'getApplicationDocumentsDirectory') {
          return tempDir.path;
        }
        return null;
      },
    );
    await GetStorage.init();
  });
  setUp(() => Get.testMode = true);
  tearDown(() async {
    Get.reset();
    await GetStorage().erase();
  });

  Future<void> pumpApp(WidgetTester tester) async {
    final client = MockClient((_) async => http.Response(sampleCsv, 200));
    final settings = SettingsController();
    final controller = ServerController(
      countryCacheStore: MemoryCountryCacheStore(),
      service: VpnGateService(client: client),
      favoritesStore: MemoryFavoritesStore(),
      settings: settings,
    );
    Get.put<SettingsController>(settings);
    Get.put<ServerController>(controller);
    Get.put<NavController>(NavController());
    Get.put<ThemeController>(ThemeController());
    Get.put<LanguageController>(LanguageController());
    controller.onInit();

    // Pump the real root (VpnApp), not just MainScreen, so the theme
    // and language Obx rebuild path is exercised.
    await tester.pumpWidget(const VpnApp());
    await tester.pumpAndSettle();
  }

  Future<void> openDrawer(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
  }

  Future<void> closeDrawer(WidgetTester tester) async {
    // Tap the scrim on the right of the drawer.
    await tester.tapAt(const Offset(700, 300));
    await tester.pumpAndSettle();
  }

  testWidgets('light theme changes the home background and keeps the '
      'menu icon visible', (tester) async {
    await pumpApp(tester);

    // Dark by default.
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor,
      const Color(0xFF0A0F0A),
    );

    await openDrawer(tester);
    await tester.tap(find.text('Dark theme'));
    await tester.pumpAndSettle();
    await closeDrawer(tester);

    // The home background is light now — not stuck dark.
    final lightBg =
        tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor;
    expect(lightBg, const Color(0xFFF4F6F1));

    // The menu icon is dark text on the light background: visible,
    // not dark-on-dark as in the reported bug.
    final menuIcon = tester.widget<Icon>(find.byIcon(Icons.menu));
    expect(menuIcon.color, isNot(lightBg));

    // Same for the timer text.
    final timer = tester.widget<Text>(find.text('00:00:00'));
    expect(timer.style?.color, isNot(lightBg));
  });

  testWidgets('switching to Urdu changes visible labels and persists',
      (tester) async {
    await pumpApp(tester);

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Disconnected'), findsOneWidget);

    await openDrawer(tester);
    // The Language section sits below Appearance — visible as-is.
    await tester.tap(find.text('اردو'));
    await tester.pumpAndSettle();

    // Drawer labels switch too.
    expect(find.text('ڈارک تھیم'), findsOneWidget);
    await closeDrawer(tester);

    // Bottom nav and home pill are Urdu now.
    expect(find.text('ہوم'), findsOneWidget);
    expect(find.text('Home'), findsNothing);
    expect(find.text('منقطع'), findsOneWidget);

    // The choice is stored and a fresh controller reads it back.
    expect(GetStorage().read<String>('language'), 'ur');
    expect(LanguageController().language.value, 'ur');

    // And back to English.
    await openDrawer(tester);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await closeDrawer(tester);

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Disconnected'), findsOneWidget);
    expect(GetStorage().read<String>('language'), 'en');
  });
}
