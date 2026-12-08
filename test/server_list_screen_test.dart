import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vpn_app/controllers/server_controller.dart';
import 'package:vpn_app/screens/server_list_screen.dart';
import 'package:vpn_app/services/favorites_store.dart';
import 'package:vpn_app/services/vpngate_service.dart';

import 'vpngate_parse_test.dart';

void main() {
  setUp(() => Get.testMode = true);
  tearDown(() => Get.reset());

  testWidgets('shows servers, search and the Day 2 note', (tester) async {
    final client = MockClient((_) async => http.Response(sampleCsv, 200));
    final controller = ServerController(
      service: VpnGateService(client: client),
      favoritesStore: MemoryFavoritesStore(),
    );
    Get.put<ServerController>(controller);
    controller.onInit();

    await tester.pumpWidget(
      const GetMaterialApp(home: ServerListScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('VPN'), findsOneWidget);
    expect(find.text('Japan'), findsWidgets);
    expect(find.text('Germany'), findsOneWidget);
    expect(find.text('Pick a server. Connect comes on Day 2.'), findsOneWidget);

    await tester.enterText(
      find.byType(TextField),
      'germany',
    );
    await tester.pump();
    expect(find.text('Germany'), findsOneWidget);
    expect(find.text('Japan'), findsNothing);
  });
}
