import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vpn_app/controllers/server_controller.dart';
import 'package:vpn_app/services/favorites_store.dart';
import 'package:vpn_app/services/vpngate_service.dart';

import 'vpngate_parse_test.dart';

ServerController _makeController({int status = 200, String body = sampleCsv}) {
  final client = MockClient((_) async => http.Response(body, status));
  return ServerController(
    service: VpnGateService(client: client),
    favoritesStore: MemoryFavoritesStore(),
  );
}

void main() {
  setUp(() => Get.testMode = true);
  tearDown(() => Get.reset());

  test('loads servers and clears loading', () async {
    final controller = _makeController();
    controller.onInit();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(controller.isLoading.value, isFalse);
    expect(controller.errorMessage.value, isEmpty);
    expect(controller.servers.length, 3);
  });

  test('search filters by country code', () async {
    final controller = _makeController();
    controller.onInit();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    controller.setSearch('JP');
    expect(controller.visibleServers.length, 2);
    controller.setSearch('germany');
    expect(controller.visibleServers.length, 1);
    controller.setSearch('zzz');
    expect(controller.visibleServers, isEmpty);
  });

  test('sort fastest puts highest speed first', () async {
    final controller = _makeController();
    controller.onInit();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    controller.setSort(ServerSort.fastest);
    expect(controller.visibleServers.first.speedBps, 387797126);
  });

  test('sort lowest ping puts smallest ping first', () async {
    final controller = _makeController();
    controller.onInit();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    controller.setSort(ServerSort.lowestPing);
    expect(controller.visibleServers.first.ping, 12);
  });

  test('bestServerPerCountry keeps one per country, the fastest', () async {
    final controller = _makeController();
    controller.onInit();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final best = controller.bestServerPerCountry;
    // Two Japans in the sample, one Germany: one row per country.
    expect(best.length, 2);
    expect(best[0].country, 'Japan');
    // The faster Japan (387 Mbps), not the slower one (234 Mbps).
    expect(best[0].hostname, 'public-vpn-197');
    expect(best[1].country, 'Germany');
  });

  test('bestServerPerCountry follows the search filter', () async {
    final controller = _makeController();
    controller.onInit();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    controller.setSearch('germany');
    final best = controller.bestServerPerCountry;
    expect(best.length, 1);
    expect(best[0].country, 'Germany');
  });

  test('favorite toggle persists in the store', () async {
    final store = MemoryFavoritesStore();
    final client = MockClient((_) async => http.Response(sampleCsv, 200));
    final controller = ServerController(
      service: VpnGateService(client: client),
      favoritesStore: store,
    );
    controller.onInit();
    await Future<void>.delayed(const Duration(milliseconds: 200));

    expect(controller.isFavorite('public-vpn-197'), isFalse);
    await controller.toggleFavorite('public-vpn-197');
    expect(controller.isFavorite('public-vpn-197'), isTrue);
    expect(store.load(), contains('public-vpn-197'));
    await controller.toggleFavorite('public-vpn-197');
    expect(controller.isFavorite('public-vpn-197'), isFalse);
    expect(store.load(), isNot(contains('public-vpn-197')));
  });

  test('sets an error message when the api fails', () async {
    final controller = _makeController(status: 500, body: 'error');
    controller.onInit();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(controller.servers, isEmpty);
    expect(controller.errorMessage.value, isNotEmpty);
  });

  test('sets an error message when the list is empty', () async {
    final controller = _makeController(
      body: '*vpn_servers\n#HostName,IP\n',
    );
    controller.onInit();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(controller.errorMessage.value, isNotEmpty);
  });
}
