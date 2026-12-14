import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/connection_controller.dart';
import '../controllers/nav_controller.dart';
import '../controllers/server_controller.dart';
import '../models/vpn_server.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/country_flag.dart';
import '../widgets/server_stat_card.dart';
import '../widgets/signal_bars.dart';

/// Full-screen server details: flag hero, ping/speed/sessions/uptime
/// stat cards, IP + hostname, favorite star, and Set as current.
class ServerDetailScreen extends StatelessWidget {
  const ServerDetailScreen({super.key, required this.server});

  final VpnServer server;

  void _setAsCurrent(BuildContext context) {
    Get.find<ServerController>().selectServer(server);
    Navigator.of(context).pop();
    Get.find<NavController>().goHome();
    // Already on a tunnel: switch to the new server right away
    // instead of making the user tap power twice (disconnect,
    // then connect).
    if (Get.isRegistered<ConnectionController>()) {
      final connection = Get.find<ConnectionController>();
      if (connection.isConnected || connection.isConnecting) {
        unawaited(connection.connect(server));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ServerController>();
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.arrow_back, color: AppColors.text),
                  ),
                  Expanded(
                    child: Text(
                      AppStrings.serverDetails,
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Obx(() {
                    final favorite = controller.isFavorite(server.hostname);
                    return IconButton(
                      onPressed: () =>
                          controller.toggleFavorite(server.hostname),
                      icon: Icon(
                        favorite ? Icons.star : Icons.star_border,
                        color: favorite ? AppColors.star : AppColors.muted,
                      ),
                    );
                  }),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  _HeroCard(server: server),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ServerStatCard(
                          icon: Icons.network_ping,
                          label: AppStrings.ping,
                          value: server.pingText,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ServerStatCard(
                          icon: Icons.speed,
                          label: AppStrings.speed,
                          value: server.speedText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ServerStatCard(
                          icon: Icons.people_outline,
                          label: AppStrings.sessions,
                          value: server.sessions > 0
                              ? '${server.sessions}'
                              : '—',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ServerStatCard(
                          icon: Icons.schedule,
                          label: AppStrings.uptime,
                          value: server.uptimeText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        _InfoRow(AppStrings.ip, server.ip),
                        _InfoRow(AppStrings.hostname, server.hostname),
                        _InfoRow(AppStrings.country, server.country),
                        _InfoRow(
                          AppStrings.serverList,
                          switch (server.source) {
                            2 => AppStrings.list2,
                            3 => AppStrings.list3,
                            _ => AppStrings.list1,
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppStrings.tapToConnect,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => _setAsCurrent(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.neon,
                    foregroundColor: AppColors.onNeon,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    AppStrings.setAsCurrent,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.server});

  final VpnServer server;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CountryFlag(countryCode: server.countryCode, size: 56),
          const SizedBox(width: 14),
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
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  server.hostname,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              ],
            ),
          ),
          SignalBars(ping: server.ping),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(label, style: TextStyle(color: AppColors.muted)),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
