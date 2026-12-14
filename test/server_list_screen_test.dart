import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vpn_app/controllers/connection_controller.dart';
import 'package:vpn_app/controllers/nav_controller.dart';
import 'package:vpn_app/controllers/server_controller.dart';
import 'package:vpn_app/screens/main_screen.dart';
import 'package:vpn_app/services/country_cache_store.dart';
import 'package:vpn_app/services/favorites_store.dart';
import 'package:vpn_app/services/vpngate_service.dart';

import 'fake_vpn_engine.dart';
import 'vpngate_parse_test.dart';

void main() {
  setUp(() => Get.testMode = true);
  tearDown(() => Get.reset());

  Future<void> pumpApp(WidgetTester tester) async {
    final client = MockClient((_) async => http.Response(sampleCsv, 200));
    final controller = ServerController(
      countryCacheStore: MemoryCountryCacheStore(),
      service: VpnGateService(client: client),
      favoritesStore: MemoryFavoritesStore(),
    );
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
  }

  testWidgets('server tab lists servers, sections and search',
      (tester) async {
    await pumpApp(tester);

    // Home tab first.
    expect(find.text('Disconnected'), findsOneWidget);

    // Go to the Servers tab.
    await tester.tap(find.byTooltip('Servers'));
    await tester.pumpAndSettle();

    expect(find.text('Server'), findsOneWidget);
    expect(find.text('Countries'), findsOneWidget);
    expect(find.text('Free use for you'), findsOneWidget);
    expect(find.text('Japan'), findsWidgets);
    expect(find.text('Germany'), findsOneWidget);

    // No Pro/Premium section anywhere in the app.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('Pro Server use'), findsNothing);
    expect(find.text('Premium'), findsNothing);

    // Scroll back to the top before searching.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 1000));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'germany');
    // Search is debounced (300 ms) — advance past it.
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Germany'), findsOneWidget);
    expect(find.text('Japan'), findsNothing);
  });

  testWidgets('tapping a server shows detail and Set as current',
      (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Servers'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Germany'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Germany'));
    await tester.pumpAndSettle();
    expect(find.text('Set as current'), findsOneWidget);
    expect(find.text('203.0.113.5'), findsOneWidget);

    await tester.tap(find.text('Set as current'));
    await tester.pumpAndSettle();

    // Back on Home, the picked server is the current one.
    expect(find.text('Disconnected'), findsOneWidget);
    expect(find.text('Germany'), findsOneWidget);
  });

  testWidgets('favorite star toggles and Favorites tab filters',
      (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Servers'));
    await tester.pumpAndSettle();

    // Favorite the Germany server (its tile's star).
    await tester.ensureVisible(find.byIcon(Icons.star_border).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.star_border).last);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Favorites'));
    await tester.pumpAndSettle();

    expect(find.text('Favorites only'), findsOneWidget);
    expect(find.text('Germany'), findsOneWidget);
    expect(find.text('Japan'), findsNothing);
  });

  testWidgets('List 1 / List 2 chips separate the server lists',
      (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Servers'));
    await tester.pumpAndSettle();

    // Sample servers are all List 1; List 2 is empty here.
    expect(find.text('List 1 (3)'), findsOneWidget);
    expect(find.text('List 2 (0)'), findsOneWidget);
    expect(find.text('List 3 (0)'), findsOneWidget);
    expect(find.text('Japan'), findsWidgets);

    await tester.tap(find.text('List 2 (0)'));
    await tester.pumpAndSettle();
    expect(
      find.text('No servers in this list right now.'),
      findsOneWidget,
    );
    expect(find.text('Japan'), findsNothing);

    await tester.tap(find.text('List 1 (3)'));
    await tester.pumpAndSettle();
    expect(find.text('List 1'), findsOneWidget);
    expect(find.text('Japan'), findsWidgets);
  });
}
