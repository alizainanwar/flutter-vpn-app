import 'package:flutter/material.dart';

import '../models/vpn_server.dart';

/// One row in the server list: country, IP, ping, speed, sessions.
class ServerTile extends StatelessWidget {
  const ServerTile({
    super.key,
    required this.server,
    required this.isFavorite,
    required this.onFavorite,
    required this.onTap,
  });

  final VpnServer server;
  final bool isFavorite;
  final VoidCallback onFavorite;
  final VoidCallback onTap;

  Color _pingColor(int ping) {
    if (ping <= 50) return const Color(0xFF22C55E);
    if (ping <= 150) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF16213A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 6,
        ),
        leading: CircleAvatar(
          backgroundColor: const Color(0xFF22C55E),
          child: Text(
            server.countryCode.isEmpty
                ? '?'
                : server.countryCode.substring(0, 1).toUpperCase(),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          server.country,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          '${server.ip}  •  ${server.sessions} sessions  •  up ${server.uptimeText}',
          style: const TextStyle(color: Color(0xFF9AA5B1)),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  server.speedText,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${server.ping} ms',
                  style: TextStyle(
                    color: _pingColor(server.ping),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 6),
            IconButton(
              onPressed: onFavorite,
              icon: Icon(
                isFavorite ? Icons.star : Icons.star_border,
                color: isFavorite
                    ? const Color(0xFFF59E0B)
                    : const Color(0xFF9AA5B1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
