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

  testWidgets('download and upload sit centred in the middle', (tester) async {
    await pumpApp(tester);

    // The value texts sit centred inside their columns (the labels carry
    // a leading arrow icon, so they are offset from their column centre).
    final downloadX = tester.getCenter(find.text('0.00 MBp/s').first).dx;
    final uploadX = tester.getCenter(find.text('0.00 MBp/s').last).dx;
    // The pair is centred as a group: their midpoint is the screen centre.
    expect((downloadX + uploadX) / 2, closeTo(400, 2));
    // Download on the left, Upload on the right, with a gap between them.
    expect(downloadX, lessThan(uploadX));
    expect(uploadX - downloadX, greaterThan(100));
  });

  testWidgets('tapping a bottom tab does not move the other tabs',
      (tester) async {
    await pumpApp(tester);

    Offset center(String key) =>
        tester.getCenter(find.byKey(ValueKey(key)));
    final before = [
      center('nav_home'),
      center('nav_servers'),
      center('nav_favorites'),
    ];

    await tester.tap(find.byKey(const ValueKey('nav_servers')));
    await tester.pumpAndSettle();

    final after = [
      center('nav_home'),
      center('nav_servers'),
      center('nav_favorites'),
    ];
    for (var i = 0; i < 3; i++) {
      expect(after[i].dx, closeTo(before[i].dx, 0.5));
      expect(after[i].dy, closeTo(before[i].dy, 0.5));
    }
    // And the tap did switch to the server list.
    expect(find.text('Server'), findsOneWidget);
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
