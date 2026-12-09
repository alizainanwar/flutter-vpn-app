import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vpn_app/controllers/connection_controller.dart';
import 'package:vpn_app/controllers/nav_controller.dart';
import 'package:vpn_app/controllers/server_controller.dart';
import 'package:vpn_app/screens/main_screen.dart';
import 'package:vpn_app/services/favorites_store.dart';
import 'package:vpn_app/services/vpn_engine.dart';
import 'package:vpn_app/services/vpngate_service.dart';

import 'fake_vpn_engine.dart';
import 'vpngate_parse_test.dart';

void main() {
  setUp(() => Get.testMode = true);
  tearDown(() => Get.reset());

  late FakeVpnEngine fakeEngine;

  Future<void> pumpApp(WidgetTester tester) async {
    final client = MockClient((_) async => http.Response(sampleCsv, 200));
    final controller = ServerController(
      service: VpnGateService(client: client),
      favoritesStore: MemoryFavoritesStore(),
    );
    fakeEngine = FakeVpnEngine();
    final connection = ConnectionController(
      engine: fakeEngine,
      servers: controller,
    );
    Get.put<ServerController>(controller);
    Get.put<NavController>(NavController());
    Get.put<ConnectionController>(connection);
    controller.onInit();
    connection.onInit();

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
    expect(find.text('0 Bp/s'), findsNWidgets(2));
    // Current server is the fastest one: Japan (388 Mbps).
    expect(find.text('Japan'), findsOneWidget);
    expect(find.text('219.100.37.211  •  Virtual'), findsOneWidget);
  });

  testWidgets('power button connects to the current server', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byIcon(Icons.power_settings_new));
    await tester.pump();

    // Connect was asked for the current server (Japan).
    expect(fakeEngine.lastConnectedServer?.country, 'Japan');
    expect(find.text('Connecting…'), findsOneWidget);

    fakeEngine.emitState(VpnConnectionState.connected);
    // Two pumps: the stream event lands after the first frame, so
    // the Obx rebuild happens on the next one.
    await tester.pump();
    await tester.pump();

    expect(find.text('Connected'), findsOneWidget);
    expect(find.text('00:00:00'), findsOneWidget);

    fakeEngine.emitTraffic(downloadBps: 2500000, uploadBps: 500000);
    await tester.pump();
    await tester.pump();
    expect(find.text('2.50 MBp/s'), findsOneWidget);
    expect(find.text('500.00 KBp/s'), findsOneWidget);

    // Tapping again disconnects.
    await tester.tap(find.byIcon(Icons.power_settings_new));
    await tester.pump();
    expect(fakeEngine.disconnectCalled, isTrue);

    // Stop the connection timer before the test ends, or the
    // test framework complains about a pending Timer.
    fakeEngine.emitState(VpnConnectionState.disconnected);
    await tester.pump();
    await tester.pump();
    expect(find.text('Disconnected'), findsOneWidget);
  });

  testWidgets('refused connect shows the permission error', (tester) async {
    await pumpApp(tester);
    fakeEngine.connectResult = false;

    await tester.tap(find.byIcon(Icons.power_settings_new));
    await tester.pump();

    expect(find.text('Connection failed'), findsOneWidget);
    expect(find.text('VPN permission was refused.'), findsOneWidget);
  });

  testWidgets('download and upload sit centred in the middle', (tester) async {
    await pumpApp(tester);

    // Both speed columns have the same fixed width, so the pair is
    // centred as a group: their midpoint is the screen centre.
    final downloadX = tester.getCenter(find.text('0 Bp/s').first).dx;
    final uploadX = tester.getCenter(find.text('0 Bp/s').last).dx;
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
