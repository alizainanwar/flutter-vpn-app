/// A free VPN server from the server list.
class VpnServer {
  const VpnServer({
    required this.hostname,
    required this.ip,
    required this.score,
    required this.ping,
    required this.speedBps,
    required this.country,
    required this.countryCode,
    required this.sessions,
    required this.uptimeMs,
    required this.configBase64,
  });

  final String hostname;
  final String ip;
  final int score;
  final int ping; // ms
  final int speedBps; // bits per second
  final String country;
  final String countryCode; // e.g. JP
  final int sessions;
  final int uptimeMs;
  final String configBase64; // OpenVPN config, base64 — used by the OpenVPN engine

  String get speedText {
    if (speedBps >= 1000000000) {
      return '${(speedBps / 1000000000).toStringAsFixed(1)} Gbps';
    }
    if (speedBps >= 1000000) {
      return '${(speedBps / 1000000).toStringAsFixed(0)} Mbps';
    }
    if (speedBps >= 1000) {
      return '${(speedBps / 1000).toStringAsFixed(0)} Kbps';
    }
    return '$speedBps bps';
  }

  String get uptimeText {
    final days = uptimeMs ~/ 86400000;
    if (days >= 1) return '$days day${days == 1 ? '' : 's'}';
    final hours = uptimeMs ~/ 3600000;
    if (hours >= 1) return '$hours hr';
    return '${uptimeMs ~/ 60000} min';
  }

  /// Parses one CSV row. Returns null for malformed rows.
  ///
  /// Columns: HostName, IP, Score, Ping, Speed, CountryLong, CountryShort,
  /// NumVpnSessions, Uptime, TotalUsers, TotalTraffic, LogType, Operator,
  /// Message, OpenVPN_ConfigData_Base64.
  /// The Message field can itself contain commas, so a row may have more
  /// than 15 fields: the first 13 are fixed and the last one is the config.
  static VpnServer? fromCsvRow(String row) {
    final parts = row.split(',');
    if (parts.length < 15) return null;

    final config = parts.last;
    // parts[13] is Message (may be split across fields when it has commas).
    final hostname = parts[0].trim();
    final ip = parts[1].trim();
    if (hostname.isEmpty || ip.isEmpty) return null;

    return VpnServer(
      hostname: hostname,
      ip: ip,
      score: int.tryParse(parts[2].trim()) ?? 0,
      ping: int.tryParse(parts[3].trim()) ?? 0,
      speedBps: int.tryParse(parts[4].trim()) ?? 0,
      country: parts[5].trim(),
      countryCode: parts[6].trim(),
      sessions: int.tryParse(parts[7].trim()) ?? 0,
      uptimeMs: int.tryParse(parts[8].trim()) ?? 0,
      configBase64: config.trim(),
    );
  }
}

/// Parses the whole server-list CSV body into servers, skipping the
/// `*vpn_servers` marker line, the `#` header line and blank lines.
List<VpnServer> parseVpnGateCsv(String csv) {
  final servers = <VpnServer>[];
  for (final line in csv.split('\n')) {
    final row = line.trim();
    if (row.isEmpty || row.startsWith('*') || row.startsWith('#')) {
      continue;
    }
    final server = VpnServer.fromCsvRow(row);
    if (server != null) servers.add(server);
  }
  return servers;
}
