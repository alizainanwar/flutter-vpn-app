import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/nav_controller.dart';
import '../controllers/server_controller.dart';
import '../models/vpn_server.dart';
import '../theme/app_strings.dart';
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
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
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
                                decoration: BoxDecoration(
                                  color: AppColors.muted,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                AppStrings.disconnected,
                                style: TextStyle(
                                  color: AppColors.muted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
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
                            SnackBar(
                              content: Text(AppStrings.connectComesDay2),
                              backgroundColor: AppColors.surface,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppStrings.connectLandsDay2,
                          style: TextStyle(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                // Scale down on very narrow screens (or wide fonts) so
                // the pair always stays on one centred line.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _Speed(
                        icon: Icons.arrow_downward,
                        label: AppStrings.download,
                        value: '0.00 MBp/s',
                      ),
                      const SizedBox(width: 56),
                      _Speed(
                        icon: Icons.arrow_upward,
                        label: AppStrings.upload,
                        value: '0.00 MBp/s',
                      ),
                    ],
                  ),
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
            onPressed: () => Get.find<NavController>().openDrawer(),
            icon: Icon(Icons.menu, color: AppColors.text),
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
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.star, size: 14, color: AppColors.star),
                  SizedBox(width: 4),
                  Text(
                    AppStrings.premium,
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
        return Row(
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
              AppStrings.loadingServers,
              style: TextStyle(color: AppColors.muted),
            ),
          ],
        );
      }
      if (error.isNotEmpty) {
        return Row(
          children: [
            Expanded(
              child: Text(
                AppStrings.couldNotLoadServers,
                style: TextStyle(color: AppColors.text),
              ),
            ),
            TextButton(
              onPressed: onRetry,
              child: Text(
                AppStrings.retry,
                style: TextStyle(color: AppColors.neon),
              ),
            ),
          ],
        );
      }
      return Text(
        AppStrings.noServersFound,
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
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${current.ip}  •  Virtual',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            ],
          ),
        ),
        SignalBars(ping: current.ping),
        const SizedBox(width: 8),
        Text(
          '${current.ping} ms',
          style: TextStyle(
            color: AppColors.neon,
            fontWeight: FontWeight.w600,
          ),
        ),
        Icon(Icons.chevron_right, color: AppColors.muted),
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
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: AppColors.muted),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: AppColors.text,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
