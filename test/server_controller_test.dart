import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vpn_app/controllers/server_controller.dart';
import 'package:vpn_app/models/vpn_server.dart';
import 'package:vpn_app/services/country_cache_store.dart';
import 'package:vpn_app/services/favorites_store.dart';
import 'package:vpn_app/services/list3_service.dart';
import 'package:vpn_app/services/vpnbook_service.dart';
import 'package:vpn_app/services/vpngate_service.dart';

import 'vpngate_parse_test.dart';

/// Second source off by default in tests (page fails → no extra
/// servers), so existing counts stay about the main list.
VpnBookService _noExtraServers() => VpnBookService(
  client: MockClient((_) async => http.Response('down', 500)),
  ping: (ip) async => null,
);

/// Third source off by default in tests, same reason.
List3Service _noThirdServers() => List3Service(
  client: MockClient((_) async => http.Response('down', 500)),
);

ServerController _makeController({int status = 200, String body = sampleCsv}) {
  final client = MockClient((_) async => http.Response(body, status));
  return ServerController(
    countryCacheStore: MemoryCountryCacheStore(),
    service: VpnGateService(client: client),
    vpnBookService: _noExtraServers(),
    list3Service: _noThirdServers(),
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
    // Two Japans in the sample, one Germany: one row per country,
    // fastest first (Specialty is the best-of-the-best showcase).
    expect(best.length, 2);
    expect(best[0].country, 'Japan');
    // The faster Japan (387 Mbps), not the slower one (234 Mbps).
    expect(best[0].hostname, 'public-vpn-197');
    expect(best[1].country, 'Germany');
  });

  test('country A-Z shows one row per country, alphabetical', () async {
    final controller = _makeController();
    controller.onInit();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    controller.setSort(ServerSort.name);
    final visible = controller.visibleServers;
    // Not two Japan rows burying Germany: one row per country.
    expect(visible.length, 2);
    expect(visible[0].country, 'Germany');
    expect(visible[1].country, 'Japan');
    expect(visible[1].hostname, 'public-vpn-197');
    // Fastest sort still shows every server.
    controller.setSort(ServerSort.fastest);
    expect(controller.visibleServers.length, 3);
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
      countryCacheStore: MemoryCountryCacheStore(),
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

  test('second source servers merge into the list', () async {
    const page = r'''
<script>"{\"servers\":[{\"id\":\"us16\",\"name\":\"US Server 1\",\"hostname\":\"us16.example.com\",\"ipAddress\":\"203.0.113.16\",\"countryCode\":\"US\",\"countryName\":\"United States\"}]}"</script>
<p>Username: vpnbook. Password: testpass123.</p>
''';
    final bookClient = MockClient((request) async {
      if (request.url.path == '/freevpn/openvpn') {
        return http.Response(page, 200);
      }
      return http.Response(
        'client\nproto tcp\nremote 203.0.113.16 443\nauth-user-pass\n',
        200,
      );
    });
    final gateClient = MockClient(
      (_) async => http.Response(sampleCsv, 200),
    );
    final controller = ServerController(
      countryCacheStore: MemoryCountryCacheStore(),
      service: VpnGateService(client: gateClient),
      vpnBookService: VpnBookService(
        client: bookClient,
        ping: (ip) async => 210,
      ),
      list3Service: _noThirdServers(),
      favoritesStore: MemoryFavoritesStore(),
    );
    controller.onInit();
    await Future<void>.delayed(const Duration(milliseconds: 200));

    // 3 main-list servers + 1 second-source US server.
    expect(controller.servers.length, 4);
    expect(controller.errorMessage.value, isEmpty);
    controller.setSearch('united states');
    expect(controller.visibleServers.length, 1);
    expect(controller.visibleServers.first.fixedProtocol, isTrue);
    // Specialty surfaces the US server as its country's best.
    controller.setSearch('');
    final specialty = controller.bestServerPerCountry;
    expect(
      specialty.any((s) => s.countryCode == 'US'),
      isTrue,
    );
  });

  test('gigabitServers keeps only servers faster than 1 Gbps',
      () async {
    final controller = _makeController();
    controller.onInit();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    // Sample speeds are all under 1 Gbps.
    expect(controller.gigabitServers, isEmpty);

    controller.servers.add(
      const VpnServer(
        hostname: 'fast-1',
        ip: '203.0.113.99',
        score: 0,
        ping: 10,
        speedBps: 1140000000,
        country: 'Japan',
        countryCode: 'JP',
        sessions: 5,
        uptimeMs: 86400000,
        configBase64: 'Y2xpZW50',
      ),
    );
    expect(controller.gigabitServers.length, 1);
    expect(controller.gigabitServers.first.hostname, 'fast-1');
  });

  test('a country that leaves the live list stays from cache',
      () async {
    // Belarus was seen before and cached; the live sample list
    // has no Belarus. It must still show, including in Specialty.
    const belarus = VpnServer(
      hostname: 'by-best',
      ip: '203.0.113.50',
      score: 0,
      ping: 40,
      speedBps: 500000000,
      country: 'Belarus',
      countryCode: 'BY',
      sessions: 3,
      uptimeMs: 86400000,
      configBase64: 'Y2xpZW50',
    );
    final cache = MemoryCountryCacheStore([belarus]);
    final client = MockClient(
      (_) async => http.Response(sampleCsv, 200),
    );
    final controller = ServerController(
      countryCacheStore: cache,
      service: VpnGateService(client: client),
      vpnBookService: _noExtraServers(),
    list3Service: _noThirdServers(),
      favoritesStore: MemoryFavoritesStore(),
    );
    controller.onInit();
    await Future<void>.delayed(const Duration(milliseconds: 200));

    expect(
      controller.servers.any((s) => s.countryCode == 'BY'),
      isTrue,
    );
    expect(
      controller.bestServerPerCountry.any(
        (s) => s.countryCode == 'BY',
      ),
      isTrue,
    );
    // Cache keeps Belarus and learns the live countries too.
    final saved = cache.load().map((s) => s.countryCode).toSet();
    expect(saved, containsAll(<String>['BY', 'JP', 'DE']));
  });

  test('List 1 / List 2 filter separates the two sources', () async {
    final controller = _makeController();
    controller.onInit();
    await Future<void>.delayed(const Duration(milliseconds: 200));

    // Sample CSV is all List 1.
    expect(controller.countForSource(1), 3);
    expect(controller.countForSource(2), 0);
    expect(controller.countriesServers.length, 3);

    controller.servers.add(
      const VpnServer(
        hostname: 'free-us1',
        ip: '203.0.113.10',
        score: 0,
        ping: 180,
        speedBps: 0,
        country: 'United States',
        countryCode: 'US',
        sessions: 0,
        uptimeMs: 0,
        configBase64: 'Y2xpZW50',
        source: 2,
      ),
    );
    expect(controller.countForSource(2), 1);

    controller.setSourceFilter(2);
    expect(controller.countriesServers.length, 1);
    expect(controller.countriesServers.first.country, 'United States');

    controller.setSourceFilter(1);
    expect(controller.countriesServers.length, 3);
    expect(
      controller.countriesServers.any((s) => s.source == 2),
      isFalse,
    );

    // Specialty still mixes both lists.
    expect(
      controller.bestServerPerCountry.any((s) => s.source == 2),
      isTrue,
    );
  });
}
