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
import 'package:vpn_app/screens/main_screen.dart';
import 'package:vpn_app/services/country_cache_store.dart';
import 'package:vpn_app/services/favorites_store.dart';
import 'package:vpn_app/services/vpngate_service.dart';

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

  Future<ServerController> pumpApp(WidgetTester tester) async {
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
    final connection = ConnectionController(
      engine: FakeVpnEngine(),
      servers: controller,
    );
    Get.put<ConnectionController>(connection);
    controller.onInit();
    connection.onInit();

    await tester.pumpWidget(
      const GetMaterialApp(home: MainScreen()),
    );
    await tester.pumpAndSettle();
    return controller;
  }

  Future<void> goToServers(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Servers'));
    await tester.pumpAndSettle();
  }

  testWidgets('specialty tab shows one best server per country',
      (tester) async {
    await pumpApp(tester);
    await goToServers(tester);

    await tester.tap(find.text('Specialty'));
    await tester.pumpAndSettle();

    expect(find.text('Best server in each country'), findsOneWidget);
    // One Japan tile (not two), one Germany tile.
    expect(find.text('Japan'), findsOneWidget);
    expect(find.text('Germany'), findsOneWidget);
    // The faster Japan (219.100.37.211), not the slower one (.56).
    expect(find.textContaining('219.100.37.211'), findsOneWidget);
    expect(find.textContaining('219.100.37.56'), findsNothing);
  });

  testWidgets('settings gear opens the server settings sheet',
      (tester) async {
    final controller = await pumpApp(tester);
    await goToServers(tester);

    // Open the sheet from the Specialty tab, so the sort chips
    // behind it do not duplicate the sheet's chips in the tree.
    await tester.tap(find.text('Specialty'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();

    expect(find.text('Server Settings'), findsOneWidget);
    // Section titles render uppercased.
    expect(find.text('SORT BY'), findsOneWidget);
    expect(find.text('Favorites only'), findsOneWidget);
    expect(find.text('Refresh servers'), findsOneWidget);
    expect(find.text('Protocol'), findsOneWidget);
    expect(find.text('Auto-connect'), findsOneWidget);

    // Picking a sort in the sheet changes the list sort.
    await tester.tap(find.text('Lowest ping'));
    await tester.pumpAndSettle();
    expect(controller.sort.value, ServerSort.lowestPing);
  });
}
