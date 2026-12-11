import 'package:flutter/material.dart';

import '../models/vpn_server.dart';
import '../theme/app_theme.dart';
import 'country_flag.dart';
import 'signal_bars.dart';

/// One row in the server list, matching the reference design:
/// circular flag, country + location, signal bars, favorite star.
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
    if (ping <= 0) return AppColors.muted;
    if (ping <= 50) return AppColors.neon;
    if (ping <= 150) return AppColors.amber;
    return AppColors.danger;
  }

  /// IP alone when the source publishes no sessions/uptime,
  /// instead of a misleading "0 sessions • up —".
  String get _subtitle {
    if (server.sessions <= 0 && server.uptimeMs <= 0) {
      return server.ip;
    }
    return '${server.ip}  •  ${server.sessions} sessions  •  up ${server.uptimeText}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              CountryFlag(countryCode: server.countryCode, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      server.country,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  SignalBars(ping: server.ping),
                  const SizedBox(height: 4),
                  Text(
                    server.pingText,
                    style: TextStyle(
                      color: _pingColor(server.ping),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              IconButton(
                onPressed: onFavorite,
                icon: Icon(
                  isFavorite ? Icons.star : Icons.star_border,
                  color: isFavorite ? AppColors.star : AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
