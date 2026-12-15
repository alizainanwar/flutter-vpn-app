import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vpn_app/controllers/connection_controller.dart';
import 'package:vpn_app/controllers/server_controller.dart';
import 'package:vpn_app/services/country_cache_store.dart';
import 'package:vpn_app/services/favorites_store.dart';
import 'package:vpn_app/services/ip_check_service.dart';
import 'package:vpn_app/services/vpn_engine.dart';
import 'package:vpn_app/services/vpngate_service.dart';

import 'fake_vpn_engine.dart';
import 'vpngate_parse_test.dart';

/// An IP check that answers "Japan" without touching the network,
/// so the connected-state tests stay fast and deterministic.
IpCheckService _japanIpCheck() => IpCheckService(
  client: MockClient(
    (_) async => http.Response(
      '{"ip": "103.152.178.63", "country": "JP", '
      '"org": "AS12345 SoftEther Corporation"}',
      200,
    ),
  ),
);

void main() {
  setUp(() => Get.testMode = true);
  tearDown(() => Get.reset());

  Future<(ServerController, ConnectionController, FakeVpnEngine)>
  setup() async {
    final client = MockClient((_) async => http.Response(sampleCsv, 200));
    final servers = ServerController(
      countryCacheStore: MemoryCountryCacheStore(),
      service: VpnGateService(client: client),
      favoritesStore: MemoryFavoritesStore(),
    );
    final engine = FakeVpnEngine();
    final connection = ConnectionController(
      engine: engine,
      servers: servers,
      ipCheck: _japanIpCheck(),
      ipCheckSettle: Duration.zero,
      ipCheckRetry: Duration.zero,
    );
    Get.put<ServerController>(servers);
    Get.put<ConnectionController>(connection);
    servers.onInit();
    connection.onInit();
    await servers.loadServers();
    return (servers, connection, engine);
  }

  test('starts disconnected with a zero timer and zero speeds', () async {
    final (_, connection, _) = await setup();

    expect(connection.state.value, VpnConnectionState.disconnected);
    expect(connection.durationText, '00:00:00');
    expect(connection.downloadText, '0 Bp/s');
    expect(connection.uploadText, '0 Bp/s');
  });

  test('connect uses the current server and follows engine stages',
      () async {
    final (_, connection, engine) = await setup();

    await connection.connect();

    // Current server is the fastest one: Japan.
    expect(engine.lastConnectedServer?.country, 'Japan');
    expect(engine.lastUseTcp, false);
    expect(connection.state.value, VpnConnectionState.connecting);
    expect(connection.connectedServer.value?.country, 'Japan');

    engine.emitState(VpnConnectionState.connected);
    await Future<void>.delayed(Duration.zero);
    expect(connection.state.value, VpnConnectionState.connected);

    engine.emitTraffic(downloadBps: 2500000, uploadBps: 500000);
    await Future<void>.delayed(Duration.zero);
    expect(connection.downloadText, '2.50 MBp/s');
    expect(connection.uploadText, '500.00 KBp/s');
  });

  test('timer counts while connected and resets on disconnect', () async {
    final (_, connection, engine) = await setup();

    await connection.connect();
    engine.emitState(VpnConnectionState.connected);
    await Future<void>.delayed(const Duration(seconds: 2));
    expect(connection.connectedSeconds.value, greaterThanOrEqualTo(1));

    engine.emitState(VpnConnectionState.disconnected);
    await Future<void>.delayed(Duration.zero);
    expect(connection.connectedSeconds.value, 0);
    expect(connection.durationText, '00:00:00');
    expect(connection.connectedServer.value, isNull);
  });

  test('toggle disconnects while connected', () async {
    final (_, connection, engine) = await setup();

    await connection.connect();
    engine.emitState(VpnConnectionState.connected);
    await Future<void>.delayed(Duration.zero);

    await connection.toggleConnection();
    expect(engine.disconnectCalled, isTrue);
  });

  test('refused engine connect reports the permission error', () async {
    final (_, connection, engine) = await setup();
    engine.connectResult = false;

    await connection.connect();

    expect(connection.state.value, VpnConnectionState.error);
    expect(connection.errorMessage.value, 'VPN permission was refused.');
  });

  test('engine error stage shows a generic retry message', () async {
    final (_, connection, engine) = await setup();

    await connection.connect();
    engine.emitState(VpnConnectionState.error);
    await Future<void>.delayed(Duration.zero);

    expect(connection.state.value, VpnConnectionState.error);
    expect(
      connection.errorMessage.value,
      'Could not connect. Try another server.',
    );
  });

  testWidgets('connect times out and tries the next server',
      (tester) async {
    final (_, connection, engine) = await setup();

    await connection.connect();
    expect(engine.lastConnectedServer?.hostname, 'public-vpn-197');
    expect(engine.lastUseTcp, false);
    expect(connection.state.value, VpnConnectionState.connecting);

    // 25s without an answer: the next server is tried, still connecting.
    await tester.pump(const Duration(seconds: 26));
    await tester.pump();
    expect(engine.lastConnectedServer?.hostname, 'public-vpn-94');
    expect(engine.lastUseTcp, false);
    expect(connection.state.value, VpnConnectionState.connecting);

    await connection.disconnect();
  });

  testWidgets('after UDP attempts time out it retries over TCP',
      (tester) async {
    final (_, connection, engine) = await setup();

    await connection.connect();
    await tester.pump(const Duration(seconds: 26));
    await tester.pump();
    expect(engine.lastConnectedServer?.hostname, 'public-vpn-94');
    expect(engine.lastUseTcp, false);

    await tester.pump(const Duration(seconds: 26));
    await tester.pump();
    expect(engine.lastConnectedServer?.hostname, 'public-vpn-197');
    expect(engine.lastUseTcp, true);
    expect(connection.state.value, VpnConnectionState.connecting);

    await connection.disconnect();
  });

  test('engine connect throwing moves to the next server', () async {
    final (_, connection, engine) = await setup();
    engine.throwOnConnectCount = 1;

    await connection.connect();
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(engine.lastConnectedServer?.hostname, 'public-vpn-94');
    expect(connection.state.value, VpnConnectionState.connecting);

    await connection.disconnect();
  });

  test('formatDuration pads hours, minutes and seconds', () {
    expect(formatDuration(0), '00:00:00');
    expect(formatDuration(61), '00:01:01');
    expect(formatDuration(3661), '01:01:01');
  });

  test('fetches the public IP when connected, clears it on disconnect',
      () async {
    final (_, connection, engine) = await setup();

    expect(connection.publicIp.value, isNull);
    await connection.connect();
    engine.emitState(VpnConnectionState.connected);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(connection.publicIp.value, isNotNull);
    expect(connection.publicIp.value!.ip, '103.152.178.63');
    expect(connection.publicIp.value!.countryCode, 'JP');
    expect(connection.publicIp.value!.isPakistan, isFalse);
    expect(connection.publicIpFailed.value, isFalse);

    await connection.disconnect();
    expect(connection.publicIp.value, isNull);
    expect(connection.publicIpFailed.value, isFalse);
  });

  test('switching server while connected disconnects first', () async {
    final (servers, connection, engine) = await setup();

    await connection.connect();
    engine.emitState(VpnConnectionState.connected);
    await Future<void>.delayed(Duration.zero);
    expect(connection.isConnected, isTrue);

    final germany =
        servers.servers.firstWhere((s) => s.country == 'Germany');
    await connection.connect(germany);

    expect(engine.disconnectCalled, isTrue);
    expect(engine.lastConnectedServer?.country, 'Germany');
    expect(connection.state.value, VpnConnectionState.connecting);
    expect(connection.connectedServer.value?.country, 'Germany');

    await connection.disconnect();
  });

  test('a hung engine start times out and tries the next server',
      () async {
    final client = MockClient((_) async => http.Response(sampleCsv, 200));
    final servers = ServerController(
      countryCacheStore: MemoryCountryCacheStore(),
      service: VpnGateService(client: client),
      favoritesStore: MemoryFavoritesStore(),
    );
    final engine = FakeVpnEngine()..hangOnConnectCount = 1;
    final connection = ConnectionController(
      engine: engine,
      servers: servers,
      ipCheck: _japanIpCheck(),
      ipCheckSettle: Duration.zero,
      ipCheckRetry: Duration.zero,
      connectStartTimeout: const Duration(milliseconds: 100),
    );
    Get.put<ServerController>(servers);
    Get.put<ConnectionController>(connection);
    servers.onInit();
    connection.onInit();
    await servers.loadServers();

    await connection.connect();

    // First attempt (Japan) hung and timed out; the retry moved to
    // the next visible server instead of sticking on "Connecting..."
    // forever.
    expect(engine.lastConnectedServer?.hostname, 'public-vpn-94');
    expect(connection.state.value, VpnConnectionState.connecting);

    await connection.disconnect();
  });

  test('a hung start on every attempt ends in the error state',
      () async {
    final client = MockClient((_) async => http.Response(sampleCsv, 200));
    final servers = ServerController(
      countryCacheStore: MemoryCountryCacheStore(),
      service: VpnGateService(client: client),
      favoritesStore: MemoryFavoritesStore(),
    );
    final engine = FakeVpnEngine()..hangOnConnectCount = 10;
    final connection = ConnectionController(
      engine: engine,
      servers: servers,
      ipCheck: _japanIpCheck(),
      ipCheckSettle: Duration.zero,
      ipCheckRetry: Duration.zero,
      connectStartTimeout: const Duration(milliseconds: 50),
    );
    Get.put<ServerController>(servers);
    Get.put<ConnectionController>(connection);
    servers.onInit();
    connection.onInit();
    await servers.loadServers();

    await connection.connect();
    await Future<void>.delayed(const Duration(seconds: 1));

    expect(connection.state.value, VpnConnectionState.error);
    expect(
      connection.errorMessage.value,
      'Could not connect. Check your internet and try another server.',
    );

    await connection.disconnect();
  });

  test('a failed IP check flags it instead of spinning forever', () async {
    final servers = ServerController(
      countryCacheStore: MemoryCountryCacheStore(),
      service: VpnGateService(
        client: MockClient((_) async => http.Response(sampleCsv, 200)),
      ),
      favoritesStore: MemoryFavoritesStore(),
    );
    final engine = FakeVpnEngine();
    final connection = ConnectionController(
      engine: engine,
      servers: servers,
      ipCheck: IpCheckService(
        client: MockClient((_) async => http.Response('error', 500)),
      ),
      ipCheckSettle: Duration.zero,
      ipCheckRetry: Duration.zero,
    );
    Get.put<ServerController>(servers);
    Get.put<ConnectionController>(connection);
    servers.onInit();
    connection.onInit();
    await servers.loadServers();

    await connection.connect();
    engine.emitState(VpnConnectionState.connected);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(connection.publicIp.value, isNull);
    expect(connection.publicIpFailed.value, isTrue);

    await connection.disconnect();
    expect(connection.publicIpFailed.value, isFalse);
  });

  test('a Pakistan IP while connected means the traffic is leaking',
      () async {
    final client = MockClient((_) async => http.Response(
      '{"ip": "39.40.1.2", "country": "PK", "org": "AS1234 PTCL"}',
      200,
    ));
    final servers = ServerController(
      countryCacheStore: MemoryCountryCacheStore(),
      service: VpnGateService(
        client: MockClient((_) async => http.Response(sampleCsv, 200)),
      ),
      favoritesStore: MemoryFavoritesStore(),
    );
    final engine = FakeVpnEngine();
    final connection = ConnectionController(
      engine: engine,
      servers: servers,
      ipCheck: IpCheckService(client: client),
      ipCheckSettle: Duration.zero,
      ipCheckRetry: Duration.zero,
    );
    Get.put<ServerController>(servers);
    Get.put<ConnectionController>(connection);
    servers.onInit();
    connection.onInit();
    await servers.loadServers();

    await connection.connect();
    engine.emitState(VpnConnectionState.connected);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(connection.publicIp.value, isNotNull);
    expect(connection.publicIp.value!.isPakistan, isTrue);

    await connection.disconnect();
  });

  test('formatSpeed picks matching units', () {
    expect(formatSpeed(0), '0 Bp/s');
    expect(formatSpeed(1500), '1.50 KBp/s');
    expect(formatSpeed(1234567), '1.23 MBp/s');
  });

  test('Auto keeps moving to the next server until connected',
      () async {
    final (_, connection, engine) = await setup();
    // First two servers fail to start; Auto must not stop.
    engine.throwOnConnectCount = 2;

    await connection.toggleAuto();
    await Future<void>.delayed(Duration.zero);

    expect(connection.autoMode.value, isTrue);
    expect(connection.autoAttempts.value, 3);
    expect(connection.state.value, VpnConnectionState.connecting);

    engine.emitState(VpnConnectionState.connected);
    await Future<void>.delayed(Duration.zero);

    // Connected: Auto's job is done, tunnel stays up.
    expect(connection.autoMode.value, isFalse);
    expect(connection.isConnected, isTrue);
  });

  test('tapping Auto again stops the run', () async {
    final (_, connection, engine) = await setup();

    await connection.toggleAuto();
    await Future<void>.delayed(Duration.zero);
    expect(connection.autoMode.value, isTrue);

    await connection.toggleAuto();
    expect(connection.autoMode.value, isFalse);
    expect(
      connection.state.value,
      VpnConnectionState.disconnected,
    );
    expect(engine.disconnectCalled, isTrue);
  });

  test('connect asks for notification permission, never blocks',
      () async {
    final client = MockClient((_) async => http.Response(sampleCsv, 200));
    final servers = ServerController(
      countryCacheStore: MemoryCountryCacheStore(),
      service: VpnGateService(client: client),
      favoritesStore: MemoryFavoritesStore(),
    );
    var asks = 0;
    final engine = FakeVpnEngine();
    final connection = ConnectionController(
      engine: engine,
      servers: servers,
      ipCheck: _japanIpCheck(),
      ipCheckSettle: Duration.zero,
      ipCheckRetry: Duration.zero,
      requestNotificationPermission: () async {
        asks++;
        throw StateError('denied');
      },
    );
    Get.put<ServerController>(servers);
    Get.put<ConnectionController>(connection);
    servers.onInit();
    connection.onInit();
    await servers.loadServers();

    await connection.connect();
    await Future<void>.delayed(Duration.zero);

    // Asked once, and the failure did not stop the connect.
    expect(asks, 1);
    expect(engine.lastConnectedServer?.country, 'Japan');
    expect(connection.state.value, VpnConnectionState.connecting);
  });
}
