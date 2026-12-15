import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/vpn_server.dart';
import 'tcp_ping.dart';

/// Second free server source: a small fixed set of servers in the
/// US, Canada, UK, Germany and France — countries the main list
/// rarely has. The provider publishes the server list and a shared
/// login on one page; the login password rotates every week or
/// two, so it is read from the page on every load and never stored
/// in the app. Any failure returns an empty list, so the main
/// server list keeps working on its own.
class VpnBookService {
  VpnBookService({
    http.Client? client,
    Future<int?> Function(String ip)? ping,
  }) : _client = client ?? http.Client(),
       _ping = ping ?? ((ip) => measureTcpPingMs(ip));

  final http.Client _client;
  final Future<int?> Function(String ip) _ping;

  // Two hosts for the same page: some networks block or fail one
  // of them, so the second is tried before giving up.
  static const List<String> _pageUrls = [
    'https://www.vpnbook.com/freevpn/openvpn',
    'https://vpnbook.com/freevpn/openvpn',
  ];
  static const String _configUrl = 'https://www.vpnbook.com/api/openvpn';
  static const Duration _timeout = Duration(seconds: 20);
  static const Map<String, String> _headers = {
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 '
        '(KHTML, like Gecko) Chrome/120.0 Mobile Safari/537.36',
  };

  Future<List<VpnServer>> fetchServers() async {
    try {
      VpnBookPage? parsed;
      for (final url in _pageUrls) {
        try {
          final page = await _client
              .get(Uri.parse(url), headers: _headers)
              .timeout(_timeout);
          if (page.statusCode != 200) continue;
          parsed = parseVpnBookPage(page.body);
          if (parsed != null) break;
        } catch (_) {
          continue;
        }
      }
      if (parsed == null) return const [];
      final page = parsed;
      final built = await Future.wait(
        page.servers.map(
          (s) => _buildServer(s, page.username, page.password),
        ),
      );
      return built.whereType<VpnServer>().toList();
    } catch (_) {
      return const [];
    }
  }

  Future<VpnServer?> _buildServer(
    Map<String, dynamic> server,
    String username,
    String password,
  ) async {
    try {
      final ip = server['ipAddress'] as String;
      final uri = Uri.parse(_configUrl).replace(
        queryParameters: {
          'hostname': server['hostname'] as String,
          // TCP 443 (the HTTPS port) gets through firewalls and
          // DPI best; these servers do not listen on UDP 1194.
          'protocol': 'tcp443',
          'ip': ip,
        },
      );
      // Config download and ping measurement run side by side.
      // One retry: a single dropped request should not hide a
      // whole server from the list.
      Future<http.Response> fetchConfig() async {
        try {
          return await _client
              .get(uri, headers: _headers)
              .timeout(_timeout);
        } catch (_) {
          return _client.get(uri, headers: _headers).timeout(_timeout);
        }
      }

      final configFuture = fetchConfig();
      final pingFuture = _ping(ip);
      final config = await configFuture;
      final ping = await pingFuture;
      if (config.statusCode != 200 ||
          !config.body.contains('remote ')) {
        return null;
      }
      return VpnServer(
        // Neutral id: favorites key + temp file name. The real
        // hostname stays in the config request only.
        hostname: 'free-${server['id']}',
        ip: ip,
        score: 0,
        ping: ping ?? 0,
        speedBps: 0,
        country: server['countryName'] as String,
        countryCode: server['countryCode'] as String,
        sessions: 0,
        uptimeMs: 0,
        configBase64: base64Encode(utf8.encode(config.body)),
        username: username,
        password: password,
        fixedProtocol: true,
        source: 2,
      );
    } catch (_) {
      return null;
    }
  }
}

/// What the provider page carries: the server list plus the shared
/// login (username + current password).
class VpnBookPage {
  const VpnBookPage({
    required this.servers,
    required this.username,
    required this.password,
  });

  final List<Map<String, dynamic>> servers;
  final String username;
  final String password;
}

/// Parses the provider page. The server list sits in the page's
/// embedded JSON; the login sits in the FAQ text. Null when
/// anything is missing — the caller then shows no servers from
/// this source instead of broken ones.
VpnBookPage? parseVpnBookPage(String html) {
  // The embedded JSON escapes its quotes in the raw HTML.
  final text = html.replaceAll(r'\"', '"');
  final serversMatch = RegExp(
    r'"servers":(\[\{"id".*?\])',
  ).firstMatch(text);
  // No dot in the capture: the FAQ sentence ends "Password: X."
  // and the full stop is punctuation, not part of the password.
  final userMatch = RegExp(
    r'Username:\s*([A-Za-z0-9_-]+)',
  ).firstMatch(text);
  final passMatch = RegExp(
    r'Password:\s*([A-Za-z0-9_-]+)',
  ).firstMatch(text);
  if (serversMatch == null || userMatch == null || passMatch == null) {
    return null;
  }
  try {
    final raw = jsonDecode(serversMatch.group(1)!) as List;
    final servers = raw
        .whereType<Map<String, dynamic>>()
        .where(
          (s) =>
              s['id'] is String &&
              s['hostname'] is String &&
              s['ipAddress'] is String &&
              s['countryCode'] is String &&
              s['countryName'] is String,
        )
        .toList();
    if (servers.isEmpty) return null;
    return VpnBookPage(
      servers: servers,
      username: userMatch.group(1)!,
      password: passMatch.group(1)!,
    );
  } catch (_) {
    return null;
  }
}
