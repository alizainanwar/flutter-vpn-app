import 'package:http/http.dart' as http;

import '../models/vpn_server.dart';

/// Fetches the free server list from VPNGate. No API key needed.
class VpnGateService {
  VpnGateService({http.Client? client}) : _client = client ?? http.Client();

  static const String _url = 'https://www.vpngate.net/api/iphone/';

  final http.Client _client;

  Future<List<VpnServer>> fetchServers() async {
    final response = await _client
        .get(
          Uri.parse(_url),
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
