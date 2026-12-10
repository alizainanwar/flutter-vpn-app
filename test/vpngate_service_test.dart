import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vpn_app/services/vpngate_service.dart';

import 'vpngate_parse_test.dart';

void main() {
  test('fetchServers returns parsed servers on 200', () async {
    final client = MockClient(
      (_) async => http.Response(sampleCsv, 200),
    );
    final service = VpnGateService(client: client);
    final servers = await service.fetchServers();
    expect(servers.length, 3);
    expect(servers[0].country, 'Japan');
  });

  test('fetchServers falls back to the mirror when direct fails', () async {
    final client = MockClient((request) async {
      if (request.url.host.contains('jsdelivr')) {
        return http.Response(sampleCsv, 200);
      }
      throw http.ClientException('blocked');
    });
    final service = VpnGateService(client: client);
    final servers = await service.fetchServers();
    expect(servers.length, 3);
    expect(servers[0].country, 'Japan');
  });

  test('fetchServers falls back to GitHub raw when the mirror fails too',
      () async {
    final client = MockClient((request) async {
      if (request.url.host.contains('raw.githubusercontent')) {
        return http.Response(sampleCsv, 200);
      }
      throw http.ClientException('blocked');
    });
    final service = VpnGateService(client: client);
    final servers = await service.fetchServers();
    expect(servers.length, 3);
    expect(servers[0].country, 'Japan');
  });

  test('fetchServers throws on non-200 status', () async {
    final client = MockClient(
      (_) async => http.Response('error', 500),
    );
    final service = VpnGateService(client: client);
    expect(service.fetchServers(), throwsException);
  });

  test('fetchServers returns empty list for header-only csv', () async {
    final client = MockClient(
      (_) async => http.Response('*vpn_servers\n#HostName,IP\n', 200),
    );
    final service = VpnGateService(client: client);
    expect(await service.fetchServers(), isEmpty);
  });
}
