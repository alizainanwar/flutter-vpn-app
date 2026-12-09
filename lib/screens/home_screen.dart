import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/nav_controller.dart';
import '../controllers/server_controller.dart';
import '../models/vpn_server.dart';
import '../theme/app_theme.dart';
import '../widgets/about_dialog.dart';
import '../widgets/country_flag.dart';
import '../widgets/power_button.dart';
import '../widgets/signal_bars.dart';

/// Home / connect screen, matching the reference design:
/// current-server card, Disconnected pill, big timer, neon power
/// button, download/upload speeds. Disconnected for now — Connect
/// lands on Day 2, so the button never fakes a connection.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ServerController>();
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Obx(() {
          final current = controller.currentServer;
          final isLoading = controller.isLoading.value;
          final error = controller.errorMessage.value;

          return Column(
            children: [
              _TopBar(),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _CurrentServerCard(
                  server: current,
                  isLoading: isLoading,
                  error: error,
                  onRetry: controller.loadServers,
                ),
              ),
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: AppColors.muted,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Disconnected',
                                style: TextStyle(
                                  color: AppColors.muted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          '00:00:00',
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 48,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        PowerButton(
                          size: 120,
                          onTap: () =>
                              ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Connect comes on Day 2.'),
                              backgroundColor: AppColors.surface,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Connect lands on Day 2.',
                          style: TextStyle(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(24, 8, 24, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: _Speed(
                        icon: Icons.arrow_downward,
                        label: 'Download',
                        value: '0.00 MBp/s',
                      ),
                    ),
                    Expanded(
                      child: _Speed(
                        icon: Icons.arrow_upward,
                        label: 'Upload',
                        value: '0.00 MBp/s',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => showVpnAboutDialog(context),
            icon: const Icon(Icons.menu, color: AppColors.text),
          ),
          const Spacer(),
          GestureDetector(
            onTap: () => showPremiumInfoDialog(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.star, size: 14, color: AppColors.star),
                  SizedBox(width: 4),
                  Text(
                    'Premium',
                    style: TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CurrentServerCard extends StatelessWidget {
  const _CurrentServerCard({
    required this.server,
    required this.isLoading,
    required this.error,
    required this.onRetry,
  });

  final VpnServer? server;
  final bool isLoading;
  final String error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final nav = Get.find<NavController>();
    return GestureDetector(
      onTap: nav.goServers,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
        ),
        child: _cardBody(),
      ),
    );
  }

  Widget _cardBody() {
    final current = server;
    if (current == null) {
      if (isLoading) {
        return const Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                color: AppColors.neon,
                strokeWidth: 2,
              ),
            ),
            SizedBox(width: 12),
            Text(
              'Loading servers…',
              style: TextStyle(color: AppColors.muted),
            ),
          ],
        );
      }
      if (error.isNotEmpty) {
        return Row(
          children: [
            const Expanded(
              child: Text(
                'Could not load servers.',
                style: TextStyle(color: AppColors.text),
              ),
            ),
            TextButton(
              onPressed: onRetry,
              child: const Text(
                'Retry',
                style: TextStyle(color: AppColors.neon),
              ),
            ),
          ],
        );
      }
      return const Text(
        'No servers found.',
        style: TextStyle(color: AppColors.muted),
      );
    }
    return Row(
      children: [
        CountryFlag(countryCode: current.countryCode, size: 44),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                current.country,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${current.ip}  •  Virtual',
                style: const TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            ],
          ),
        ),
        SignalBars(ping: current.ping),
        const SizedBox(width: 8),
        Text(
          '${current.ping} ms',
          style: const TextStyle(
            color: AppColors.neon,
            fontWeight: FontWeight.w600,
          ),
        ),
        const Icon(Icons.chevron_right, color: AppColors.muted),
      ],
    );
  }
}

class _Speed extends StatelessWidget {
  const _Speed({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: AppColors.muted),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(color: AppColors.muted, fontSize: 13),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.text,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
