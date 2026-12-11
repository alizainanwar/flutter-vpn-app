import 'dart:convert';

import 'package:http/http.dart' as http;

/// What the internet sees as this device's address, checked while
/// the tunnel is up. If the tunnel really carries the traffic, the
/// country here is the VPN server's country — if it is still
/// Pakistan, the traffic is leaking past the tunnel (e.g. IPv6
/// bypass or the routes never applied) and blocked sites stay
/// blocked even though the app says "Connected".
class PublicIpInfo {
  const PublicIpInfo({
    required this.ip,
    required this.countryCode,
    required this.org,
  });

  /// Public IP as the internet sees it.
  final String ip;

  /// Two-letter country code, e.g. "JP" or "PK".
  final String countryCode;

  /// ISP / organisation owning the IP, e.g. "SoftEther Corporation".
  final String org;

  /// True when the visible address is still in Pakistan — the
  /// tunnel is not carrying the traffic.
  bool get isPakistan => countryCode.toUpperCase() == 'PK';
}

/// Fetches the device's public IP. Tries ipinfo.io first (free, no
/// key), then ipwho.is as a fallback — some networks block one of
/// them, and a single failed source used to leave the Home screen
/// stuck on "Checking IP…" forever.
///
/// A null result means the check itself failed (no internet, or
/// both services unreachable) — it says nothing about the tunnel.
/// Callers must show that as a failed check with a retry, not as
/// "still checking".
class IpCheckService {
  IpCheckService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _timeout = Duration(seconds: 8);

  Future<PublicIpInfo?> checkIp() async {
    return await _try(
          Uri.parse('https://ipinfo.io/json'),
          _parseIpinfo,
        ) ??
        await _try(
          Uri.parse('https://ipwho.is/'),
          _parseIpwho,
        );
  }

  Future<PublicIpInfo?> _try(
    Uri url,
    PublicIpInfo? Function(Map<String, dynamic>) parse,
  ) async {
    try {
      final response = await _client.get(url).timeout(_timeout);
      if (response.statusCode != 200) return null;
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return parse(data);
    } catch (_) {
      return null;
    }
  }

  static PublicIpInfo? _parseIpinfo(Map<String, dynamic> data) {
    final ip = data['ip'] as String?;
    final country = data['country'] as String?;
    if (ip == null || ip.isEmpty || country == null || country.isEmpty) {
      return null;
    }
    return PublicIpInfo(
      ip: ip,
      countryCode: country,
      org: (data['org'] as String?) ?? '',
    );
  }

  static PublicIpInfo? _parseIpwho(Map<String, dynamic> data) {
    if (data['success'] == false) return null;
    final ip = data['ip'] as String?;
    final country = data['country_code'] as String?;
    if (ip == null || ip.isEmpty || country == null || country.isEmpty) {
      return null;
    }
    final connection = data['connection'] as Map<String, dynamic>?;
    return PublicIpInfo(
      ip: ip,
      countryCode: country,
      org: (connection?['org'] as String?) ??
          (connection?['isp'] as String?) ??
          '',
    );
  }

  void close() => _client.close();
}
