import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/connection_controller.dart';
import '../controllers/nav_controller.dart';
import '../controllers/server_controller.dart';
import '../models/vpn_server.dart';
import '../services/vpn_engine.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/country_flag.dart';
import '../widgets/power_button.dart';
import '../widgets/signal_bars.dart';

/// Home / connect screen, matching the reference design:
/// current-server card, status pill, big timer, neon power button,
/// download/upload speeds. The power button really connects now
/// (Android, via OpenVPN); on web it explains that connect lives
/// in the Android app.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ServerController>();
    final connection = Get.find<ConnectionController>();
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Obx(() {
          final current = controller.currentServer;
          final isLoading = controller.isLoading.value;
          final error = controller.errorMessage.value;
          final state = connection.state.value;

          return Column(
            children: [
              _TopBar(),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _CurrentServerCard(
                  // While connected, show the server the tunnel is
                  // actually on — the list can be empty (e.g. a
                  // filter is active) while the tunnel stays up.
                  server: connection.connectedServer.value ?? current,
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
                                  color: _pillColor(state),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _pillText(state),
                                style: TextStyle(
                                  color: _pillColor(state),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          connection.durationText,
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 48,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        PowerButton(
                          size: 120,
                          onTap: connection.toggleConnection,
                        ),
                        const SizedBox(height: 4),
                        _HintLine(state: state, connection: connection),
                        const SizedBox(height: 14),
                        _AutoButton(connection: connection),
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
                      // Fixed widths, so the pair stays centred no
                      // matter how wide the speed values are.
                      SizedBox(
                        width: 140,
                        child: _Speed(
                          icon: Icons.arrow_downward,
                          label: AppStrings.download,
                          value: connection.downloadText,
                        ),
                      ),
                      const SizedBox(width: 56),
                      SizedBox(
                        width: 140,
                        child: _Speed(
                          icon: Icons.arrow_upward,
                          label: AppStrings.upload,
                          value: connection.uploadText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // While connected: what the internet sees as this
              // device's address. If it is still Pakistan, the
              // traffic is leaking past the tunnel.
              if (state == VpnConnectionState.connected)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                  child: _PublicIpLine(connection: connection),
                ),
            ],
          );
        }),
      ),
    );
  }
}

/// The Auto button, where Premium used to sit: one tap and the
/// app keeps moving to the next server until one connects. Tap
/// again to stop.
class _AutoButton extends StatelessWidget {
  const _AutoButton({required this.connection});

  final ConnectionController connection;

  @override
  Widget build(BuildContext context) {
    final auto = connection.autoMode.value;
    final color = auto ? AppColors.amber : AppColors.neon;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: connection.toggleAuto,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: color, width: 1.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                auto ? Icons.stop_circle_outlined : Icons.bolt,
                color: color,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                auto
                    ? AppStrings.autoTrying(
                        connection.autoAttempts.value,
                      )
                    : AppStrings.auto,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _pillText(VpnConnectionState state) {
  switch (state) {
    case VpnConnectionState.connected:
      return AppStrings.connected;
    case VpnConnectionState.connecting:
      return AppStrings.connecting;
    case VpnConnectionState.error:
      return AppStrings.connectionFailed;
    case VpnConnectionState.disconnected:
      return AppStrings.disconnected;
  }
}

Color _pillColor(VpnConnectionState state) {
  switch (state) {
    case VpnConnectionState.connected:
      return AppColors.neon;
    case VpnConnectionState.connecting:
      return AppColors.amber;
    case VpnConnectionState.error:
      return AppColors.danger;
    case VpnConnectionState.disconnected:
      return AppColors.muted;
  }
}

/// One line under the power button: a hint when idle, the error
/// when a connect failed, nothing while connecting/connected.
class _HintLine extends StatelessWidget {
  const _HintLine({required this.state, required this.connection});

  final VpnConnectionState state;
  final ConnectionController connection;

  @override
  Widget build(BuildContext context) {
    if (state == VpnConnectionState.error) {
      return Text(
        connection.errorMessage.value,
        style: TextStyle(color: AppColors.danger),
      );
    }
    if (state == VpnConnectionState.disconnected) {
      return Text(
        AppStrings.tapToConnect,
        style: TextStyle(color: AppColors.muted),
      );
    }
    if (state == VpnConnectionState.connecting) {
      final server = connection.connectedServer.value;
      if (server == null) return const SizedBox.shrink();
      return Text(
        AppStrings.connectingTo(server.country),
        style: TextStyle(color: AppColors.muted),
      );
    }
    return const SizedBox.shrink();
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
          current.pingText,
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
          mainAxisSize: MainAxisSize.min,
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

/// Public IP while connected, with a refresh button. The country
/// code shows where the traffic exits: the VPN server's country
/// when the tunnel carries it, Pakistan when it is leaking past
/// the tunnel (then the warning line shows instead).
class _PublicIpLine extends StatelessWidget {
  const _PublicIpLine({required this.connection});

  final ConnectionController connection;

  @override
  Widget build(BuildContext context) {
    final info = connection.publicIp.value;
    if (info == null && connection.publicIpFailed.value) {
      return GestureDetector(
        onTap: connection.refreshPublicIp,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.refresh, size: 14, color: AppColors.muted),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                AppStrings.ipCheckFailed,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            ),
          ],
        ),
      );
    }
    if (info == null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(
              color: AppColors.muted,
              strokeWidth: 2,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Checking IP…',
            style: TextStyle(color: AppColors.muted, fontSize: 13),
          ),
        ],
      );
    }
    final leaking = info.isPakistan;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              leaking ? Icons.warning_amber : Icons.check_circle,
              size: 14,
              color: leaking ? AppColors.danger : AppColors.neon,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                'IP: ${info.ip} • ${info.countryCode}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: leaking ? AppColors.danger : AppColors.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 4),
            GestureDetector(
              onTap: connection.refreshPublicIp,
              child: Icon(Icons.refresh, size: 16, color: AppColors.muted),
            ),
          ],
        ),
        if (leaking)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              AppStrings.ipNotRouted,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.danger, fontSize: 13),
            ),
          ),
      ],
    );
  }
}
