import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vpn_app/controllers/nav_controller.dart';
import 'package:vpn_app/controllers/server_controller.dart';
import 'package:vpn_app/screens/main_screen.dart';
import 'package:vpn_app/services/favorites_store.dart';
import 'package:vpn_app/services/vpngate_service.dart';

import 'vpngate_parse_test.dart';

void main() {
  setUp(() => Get.testMode = true);
  tearDown(() => Get.reset());

  Future<void> pumpApp(WidgetTester tester) async {
    final client = MockClient((_) async => http.Response(sampleCsv, 200));
    final controller = ServerController(
      service: VpnGateService(client: client),
      favoritesStore: MemoryFavoritesStore(),
    );
    Get.put<ServerController>(controller);
    Get.put<NavController>(NavController());
    controller.onInit();

    await tester.pumpWidget(
      const GetMaterialApp(home: MainScreen()),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('home shows disconnected state, timer and speeds',
      (tester) async {
    await pumpApp(tester);

    expect(find.text('Disconnected'), findsOneWidget);
    expect(find.text('00:00:00'), findsOneWidget);
    expect(find.text('Download'), findsOneWidget);
    expect(find.text('Upload'), findsOneWidget);
    expect(find.text('0.00 MBp/s'), findsNWidgets(2));
    // Current server is the fastest one: Japan (388 Mbps).
    expect(find.text('Japan'), findsOneWidget);
    expect(find.text('219.100.37.211  •  Virtual'), findsOneWidget);
  });

  testWidgets('power button does not fake a connection', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byIcon(Icons.power_settings_new));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Connect comes on Day 2.'), findsOneWidget);
    // Still disconnected — nothing faked.
    expect(find.text('Disconnected'), findsOneWidget);
    expect(find.text('00:00:00'), findsOneWidget);

    // Let the snackbar dismiss so no timer leaks into the next test.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('tapping the current server card opens the server list',
      (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Japan'));
    await tester.pumpAndSettle();

    expect(find.text('Server'), findsOneWidget);
    expect(find.text('Countries'), findsOneWidget);
  });
}
