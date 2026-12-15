import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vpn_app/services/vpnbook_service.dart';

/// Trimmed copy of the provider page shape: embedded JSON with
/// escaped quotes + FAQ login text. The password here is fake.
const _pageHtml = r'''
<html><body>
<script>self.__next_f.push([1,"{\"servers\":[{\"id\":\"us16\",\"name\":\"US Server 1\",\"hostname\":\"us16.example.com\",\"ipAddress\":\"203.0.113.16\",\"countryCode\":\"US\",\"countryName\":\"United States\"},{\"id\":\"uk68\",\"name\":\"UK Server 2\",\"hostname\":\"uk68.example.com\",\"ipAddress\":\"203.0.113.68\",\"countryCode\":\"GB\",\"countryName\":\"United Kingdom\"}]}"])</script>
<p>Username: vpnbook. Password: testpass123. The same login works
on every server.</p>
</body></html>
''';

const _config = '''
client
dev tun1
proto tcp
remote 203.0.113.16 443
auth-user-pass
cipher AES-256-GCM
redirect-gateway
<ca>
-----BEGIN CERTIFICATE-----
FAKE
-----END CERTIFICATE-----
</ca>
''';

MockClient _client({int pageStatus = 200, String page = _pageHtml}) {
  return MockClient((request) async {
    if (request.url.path == '/freevpn/openvpn') {
      return http.Response(page, pageStatus);
    }
    if (request.url.path == '/api/openvpn') {
      expect(request.url.queryParameters['protocol'], 'tcp443');
      return http.Response(_config, 200);
    }
    return http.Response('not found', 404);
  });
}

void main() {
  test('parses servers and the shared login from the page', () {
    final parsed = parseVpnBookPage(_pageHtml);
    expect(parsed, isNotNull);
    expect(parsed!.servers.length, 2);
    expect(parsed.username, 'vpnbook');
    expect(parsed.password, 'testpass123');
  });

  test('page without the login parses to null', () {
    expect(parseVpnBookPage('<html>nothing here</html>'), isNull);
  });

  test('fetchServers builds fixed-protocol servers with login',
      () async {
    final service = VpnBookService(
      client: _client(),
      ping: (ip) async => 210,
    );
    final servers = await service.fetchServers();

    expect(servers.length, 2);
    final us = servers.first;
    expect(us.country, 'United States');
    expect(us.countryCode, 'US');
    expect(us.ip, '203.0.113.16');
    expect(us.hostname, 'free-us16');
    expect(us.ping, 210);
    expect(us.fixedProtocol, isTrue);
    expect(us.username, 'vpnbook');
    expect(us.password, 'testpass123');
    final config = utf8.decode(base64.decode(us.configBase64));
    expect(config, contains('remote 203.0.113.16 443'));
    expect(config, contains('auth-user-pass'));
  });

  test('unmeasured ping stays unknown (0), not invented', () async {
    final service = VpnBookService(
      client: _client(),
      ping: (ip) async => null,
    );
    final servers = await service.fetchServers();
    expect(servers.first.ping, 0);
    expect(servers.first.pingText, '—');
    expect(servers.first.speedText, '—');
  });

  test('falls back to the second host when the first fails',
      () async {
    final client = MockClient((request) async {
      if (request.url.path == '/freevpn/openvpn') {
        // www host down, bare domain fine.
        return request.url.host.startsWith('www.')
            ? http.Response('down', 500)
            : http.Response(_pageHtml, 200);
      }
      return http.Response(_config, 200);
    });
    final service = VpnBookService(
      client: client,
      ping: (ip) async => 100,
    );
    expect((await service.fetchServers()).length, 2);
  });

  test('page failure returns an empty list, never throws', () async {
    final service = VpnBookService(
      client: _client(pageStatus: 500),
      ping: (ip) async => null,
    );
    expect(await service.fetchServers(), isEmpty);
  });
}
