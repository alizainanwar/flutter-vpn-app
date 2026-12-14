import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/vpn_server.dart';
import 'tcp_ping.dart';

/// Third free server source ("List 3" in the UI): a small set of
/// ready-made OpenVPN configs published for direct download, no
/// account and no login — certificate auth, TCP 443. Locations
/// that do not publish a valid config right now are skipped, and
/// two locations pointing at the same server IP collapse into
/// one row. Any failure returns an empty list; the other lists
/// are unaffected.
class List3Service {
  List3Service({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// Candidate locations in display-priority order. Order matters
  /// for IP dedupe: Germany is also in List 2, so Netherlands
  /// (only here) wins their shared server.
  static const _candidates = <(String, String, String)>[
    ('us', 'US', 'United States'),
    ('uk', 'GB', 'United Kingdom'),
    ('nl', 'NL', 'Netherlands'),
    ('sg', 'SG', 'Singapore'),
    ('ca', 'CA', 'Canada'),
    ('pl', 'PL', 'Poland'),
    ('au', 'AU', 'Australia'),
    ('it', 'IT', 'Italy'),
    ('de', 'DE', 'Germany'),
    ('fr', 'FR', 'France'),
  ];

  Future<List<VpnServer>> fetchServers() async {
    try {
      final results = await Future.wait(
        _candidates.map(_fetchOne),
      );
      final seenIps = <String>{};
      final servers = <VpnServer>[];
      for (final server in results) {
        if (server == null) continue;
        if (!seenIps.add(server.ip)) continue;
        servers.add(server);
      }
      return servers;
    } catch (_) {
      return const [];
    }
  }

  Future<VpnServer?> _fetchOne((String, String, String) candidate) async {
    final (slug, code, country) = candidate;
    try {
      final response = await _client
          .get(Uri.parse('https://vpn.fail/openvpn/vpn.fail_$slug.ovpn'))
          .timeout(const Duration(seconds: 15));
      final config = response.body;
      // Some locations answer with an HTML page instead of a
      // config; only a real OpenVPN profile counts.
      if (response.statusCode != 200 ||
          !config.contains('remote ') ||
          !config.contains('<ca>')) {
        return null;
      }
      final remote = RegExp(
        r'^remote\s+(\S+)\s+(\d+)',
        multiLine: true,
      ).firstMatch(config);
      if (remote == null) return null;
      final ip = remote.group(1)!;
      final port = int.tryParse(remote.group(2)!) ?? 443;
      final ping = await measureTcpPingMs(ip, port: port);
      return VpnServer(
        hostname: 'list3-$slug',
        ip: ip,
        score: 0,
        ping: ping ?? 0,
        speedBps: 0,
        country: country,
        countryCode: code,
        sessions: 0,
        uptimeMs: 0,
        configBase64: base64Encode(utf8.encode(config)),
        fixedProtocol: true,
        source: 3,
      );
    } catch (_) {
      return null;
    }
  }
}
