import 'package:http/http.dart' as http;

import '../models/vpn_server.dart';

/// Fetches the free server list. No API key needed.
class VpnGateService {
  VpnGateService({http.Client? client}) : _client = client ?? http.Client();

  static const String _url = 'https://www.vpngate.net/api/iphone/';

  /// Same public list, served by a CDN that browsers are allowed to read.
  /// Used only when the direct fetch fails: on the web the browser blocks
  /// the direct read, and some networks block the direct address too.
  static const String _mirrorUrl =
      'https://cdn.jsdelivr.net/gh/GeorgeXie2333/vpngate-list-mirror@latest/data/vpngate.csv';

  /// Same public list, served from GitHub directly — a third route
  /// when both the API and the CDN mirror are unreachable.
  static const String _rawMirrorUrl =
      'https://raw.githubusercontent.com/GeorgeXie2333/vpngate-list-mirror/main/data/vpngate.csv';

  final http.Client _client;

  Future<List<VpnServer>> fetchServers() async {
    Object? lastError;
    for (final url in [_url, _mirrorUrl, _rawMirrorUrl]) {
      try {
        return await _fetch(url);
      } catch (e) {
        lastError = e;
      }
    }
    throw lastError ?? Exception('Could not load servers');
  }

  Future<List<VpnServer>> _fetch(String url) async {
    final response = await _client
        .get(
          Uri.parse(url),
          headers: {
            'User-Agent':
                'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 '
                    '(KHTML, like Gecko) Chrome/120.0 Mobile Safari/537.36',
          },
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception(
        'Could not load servers (status ${response.statusCode})',
      );
    }
    return parseVpnGateCsv(response.body);
  }
}
