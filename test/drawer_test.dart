import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vpn_app/controllers/connection_controller.dart';
import 'package:vpn_app/controllers/nav_controller.dart';
import 'package:vpn_app/controllers/server_controller.dart';
import 'package:vpn_app/controllers/settings_controller.dart';
import 'package:vpn_app/controllers/theme_controller.dart';
import 'package:vpn_app/screens/main_screen.dart';
import 'package:vpn_app/services/country_cache_store.dart';
import 'package:vpn_app/services/favorites_store.dart';
import 'package:vpn_app/services/vpngate_service.dart';
import 'package:vpn_app/theme/app_theme.dart';

import 'fake_vpn_engine.dart';
import 'vpngate_parse_test.dart';

void main() {
  // GetStorage needs a documents dir; path_provider has no test
  // implementation, so point it at a temp dir.
  setUpAll(() async {
    final tempDir = await Directory.systemTemp.createTemp('vpn_test');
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
    final connection = ConnectionController(
      engine: FakeVpnEngine(),
      servers: controller,
      settings: settings,
    );
    Get.put<ConnectionController>(connection);
    controller.onInit();
    connection.onInit();

    await tester.pumpWidget(
      const GetMaterialApp(home: MainScreen()),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openDrawer(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
  }

  testWidgets('menu button opens the drawer', (tester) async {
    await pumpApp(tester);

    expect(find.text('Dark theme'), findsNothing);
    await openDrawer(tester);

    expect(find.text('Dark theme'), findsOneWidget);
    expect(find.text('Kill switch'), findsOneWidget);
    expect(find.text('Auto-connect'), findsOneWidget);
    // The Language section sits between Appearance and Connection now,
    // so Favorites first starts below the fold — scroll to it.
    await tester.drag(find.byType(ListView), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(find.text('Favorites first'), findsOneWidget);
    // The drawer scrolls: lower items are built once scrolled into view.
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('Protocol'), findsOneWidget);
    expect(find.text('Contact Admin'), findsOneWidget);
    expect(find.text('Share app'), findsOneWidget);
    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(find.text('Help / FAQ'), findsOneWidget);
    // About is the last row — one more scroll to reach it.
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('About'), findsOneWidget);
  });

  testWidgets('theme toggle switches AppColors.background', (tester) async {
    await pumpApp(tester);

    expect(AppColors.background, const Color(0xFF0A0F0A));
    await openDrawer(tester);

    await tester.tap(find.text('Dark theme'));
    await tester.pumpAndSettle();

    expect(AppColors.background, const Color(0xFFF4F6F1));
    expect(GetStorage().read<bool>('is_dark'), false);

    await tester.tap(find.text('Dark theme'));
    await tester.pumpAndSettle();

    expect(AppColors.background, const Color(0xFF0A0F0A));
    expect(GetStorage().read<bool>('is_dark'), true);
  });

  testWidgets('settings toggles persist', (tester) async {
    await pumpApp(tester);
    final settings = Get.find<SettingsController>();
    expect(settings.killSwitch.value, false);
    expect(settings.protocol.value, VpnProtocol.udp);

    await openDrawer(tester);

    await tester.tap(find.text('Kill switch'));
    await tester.pumpAndSettle();
    expect(settings.killSwitch.value, true);
    expect(GetStorage().read<bool>('kill_switch'), true);

    // Turning the kill switch on adds the "Open system VPN
    // settings" tile, so scroll to reach Auto-connect.
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Auto-connect'));
    await tester.pumpAndSettle();
    expect(settings.autoConnect.value, true);
    expect(GetStorage().read<bool>('auto_connect'), true);

    // Protocol row sits below the fold — scroll the drawer to it.
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('TCP'));
    await tester.pumpAndSettle();
    expect(settings.protocol.value, VpnProtocol.tcp);
    expect(GetStorage().read<String>('protocol'), 'tcp');
  });

  testWidgets('favorites first puts favorites at the top', (tester) async {
    await pumpApp(tester);
    final controller = Get.find<ServerController>();
    final settings = Get.find<SettingsController>();

    // Fastest first: Japan (388 Mbps) is on top.
    expect(controller.visibleServers.first.country, 'Japan');

    final germany =
        controller.servers.firstWhere((s) => s.country == 'Germany');
    await controller.toggleFavorite(germany.hostname);
    // Still Japan on top — favorites-first is off.
    expect(controller.visibleServers.first.country, 'Japan');

    await openDrawer(tester);
    // Favorites first sits below the Language section now — scroll to it.
    await tester.drag(find.byType(ListView), const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Favorites first'));
    await tester.pumpAndSettle();

    expect(settings.favoritesFirst.value, true);
    expect(GetStorage().read<bool>('favorites_first'), true);
    expect(controller.visibleServers.first.country, 'Germany');
  });
}
