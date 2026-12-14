import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vpn_app/services/list3_service.dart';

String _config(String ip) => '''
client
dev tun
proto tcp
remote $ip 443
remote-cert-tls server
cipher AES-256-CBC
<ca>
-----BEGIN CERTIFICATE-----
dummy
-----END CERTIFICATE-----
</ca>
''';

void main() {
  test('keeps valid configs, skips HTML, dedupes shared IPs', () async {
    final client = MockClient((request) async {
      final slug = request.url.pathSegments.last;
      return switch (slug) {
        'vpn.fail_us.ovpn' => http.Response(_config('203.0.113.1'), 200),
        'vpn.fail_nl.ovpn' => http.Response(_config('203.0.113.2'), 200),
        // Germany points at the same server as Netherlands.
        'vpn.fail_de.ovpn' => http.Response(_config('203.0.113.2'), 200),
        'vpn.fail_fr.ovpn' =>
          http.Response('<meta http-equiv="refresh"/>', 200),
        _ => http.Response('not found', 404),
      };
    });
    final service = List3Service(client: client);

    final servers = await service.fetchServers();

    expect(servers.map((s) => s.countryCode), ['US', 'NL']);
    expect(servers.every((s) => s.source == 3), isTrue);
    expect(servers.every((s) => s.fixedProtocol), isTrue);
    expect(servers.first.hostname, 'list3-us');
    expect(servers.first.ip, '203.0.113.1');
  });

  test('total failure returns an empty list', () async {
    final client = MockClient((_) async => http.Response('x', 500));
    final service = List3Service(client: client);

    expect(await service.fetchServers(), isEmpty);
  });
}
