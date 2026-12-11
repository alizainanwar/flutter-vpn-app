import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vpn_app/controllers/nav_controller.dart';
import 'package:vpn_app/controllers/server_controller.dart';
import 'package:vpn_app/models/vpn_server.dart';
import 'package:vpn_app/screens/server_detail_screen.dart';
import 'package:vpn_app/services/country_cache_store.dart';
import 'package:vpn_app/services/favorites_store.dart';
import 'package:vpn_app/services/vpngate_service.dart';

const _server = VpnServer(
  hostname: 'vpn123.example.net',
  ip: '203.0.113.5',
  score: 100,
  ping: 42,
  speedBps: 500000000,
  country: 'Germany',
  countryCode: 'DE',
  sessions: 12,
  uptimeMs: 172800000,
  configBase64: 'Y29uZmln',
);

void main() {
  setUp(() => Get.testMode = true);
  tearDown(() => Get.reset());

  testWidgets('detail screen shows stats and toggles favorite', (tester) async {
    final controller = ServerController(
      countryCacheStore: MemoryCountryCacheStore(),
      service: VpnGateService(
        client: MockClient((_) async => http.Response('', 200)),
      ),
      favoritesStore: MemoryFavoritesStore(),
    );
    Get.put<ServerController>(controller);
    Get.put<NavController>(NavController());

    await tester.pumpWidget(
      const GetMaterialApp(home: ServerDetailScreen(server: _server)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Server details'), findsOneWidget);
    expect(find.text('Germany'), findsWidgets);
    expect(find.text('42 ms'), findsOneWidget);
    expect(find.text('500 Mbps'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('2 days'), findsOneWidget);
    expect(find.text('203.0.113.5'), findsOneWidget);
    expect(find.text('Set as current'), findsOneWidget);

    // Favorite star toggles through the controller.
    expect(controller.isFavorite(_server.hostname), isFalse);
    await tester.tap(find.byIcon(Icons.star_border));
    await tester.pumpAndSettle();
    expect(controller.isFavorite(_server.hostname), isTrue);
    expect(find.byIcon(Icons.star), findsOneWidget);
  });
}
