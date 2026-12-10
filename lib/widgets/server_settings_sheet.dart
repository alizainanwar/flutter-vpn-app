import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/connection_controller.dart';
import '../controllers/server_controller.dart';
import '../controllers/settings_controller.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import 'sort_chips.dart';

/// Server screen settings, opened from the gear icon in the header:
/// sort, favorites, protocol, auto-connect, kill switch, refresh.
void showServerSettingsSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => const _ServerSettingsSheet(),
  );
}

class _ServerSettingsSheet extends StatelessWidget {
  const _ServerSettingsSheet();

  @override
  Widget build(BuildContext context) {
    final servers = Get.find<ServerController>();
    final settings = Get.isRegistered<SettingsController>()
        ? Get.find<SettingsController>()
        : null;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.muted,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    AppStrings.serverSettings,
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close, color: AppColors.muted),
                ),
              ],
            ),
            _SheetSection(AppStrings.sortBy),
            Obx(
              () => SortChips(
                selected: servers.sort.value,
                onSelected: servers.setSort,
              ),
            ),
            _SheetSection(AppStrings.favorites),
            Obx(
              () => SwitchListTile(
                title: Text(
                  AppStrings.favoritesOnly,
                  style: TextStyle(color: AppColors.text),
                ),
                value: servers.showFavoritesOnly.value,
                activeColor: AppColors.neon,
                contentPadding: EdgeInsets.zero,
                onChanged: (value) =>
                    servers.showFavoritesOnly.value = value,
              ),
            ),
            if (settings != null) ...[
              Obx(
                () => SwitchListTile(
                  title: Text(
                    AppStrings.favoritesFirst,
                    style: TextStyle(color: AppColors.text),
                  ),
                  subtitle: Text(
                    AppStrings.favoritesFirstSub,
                    style: TextStyle(color: AppColors.muted),
                  ),
                  value: settings.favoritesFirst.value,
                  activeColor: AppColors.neon,
                  contentPadding: EdgeInsets.zero,
                  onChanged: settings.setFavoritesFirst,
                ),
              ),
              _SheetSection(AppStrings.connection),
              Obx(() {
                final protocol = settings.protocol.value;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    AppStrings.protocol,
                    style: TextStyle(color: AppColors.text),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ProtocolChip(
                        'UDP',
                        VpnProtocol.udp,
                        protocol,
                        settings.setProtocol,
                      ),
                      const SizedBox(width: 8),
                      _ProtocolChip(
                        'TCP',
                        VpnProtocol.tcp,
                        protocol,
                        settings.setProtocol,
                      ),
                    ],
                  ),
                );
              }),
              Obx(
                () => SwitchListTile(
                  title: Text(
                    AppStrings.autoConnect,
                    style: TextStyle(color: AppColors.text),
                  ),
                  subtitle: Text(
                    AppStrings.autoConnectSub,
                    style: TextStyle(color: AppColors.muted),
                  ),
                  value: settings.autoConnect.value,
                  activeColor: AppColors.neon,
                  contentPadding: EdgeInsets.zero,
                  onChanged: settings.setAutoConnect,
                ),
              ),
              Obx(
                () => SwitchListTile(
                  title: Text(
                    AppStrings.killSwitch,
                    style: TextStyle(color: AppColors.text),
                  ),
                  subtitle: Text(
                    AppStrings.killSwitchSub,
                    style: TextStyle(color: AppColors.muted),
                  ),
                  value: settings.killSwitch.value,
                  activeColor: AppColors.neon,
                  contentPadding: EdgeInsets.zero,
                  onChanged: settings.setKillSwitch,
                ),
              ),
              // Kill switch lives in the Android system settings, so
              // offer to open that screen (Android only).
              Obx(() {
                if (!settings.killSwitch.value ||
                    defaultTargetPlatform != TargetPlatform.android) {
                  return const SizedBox.shrink();
                }
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.shield, color: AppColors.neon),
                  title: Text(
                    AppStrings.openSystemVpnSettings,
                    style: TextStyle(color: AppColors.text),
                  ),
                  subtitle: Text(
                    AppStrings.killSwitchSystemNote,
                    style: TextStyle(color: AppColors.muted),
                  ),
                  onTap: () {
                    if (Get.isRegistered<ConnectionController>()) {
                      Get.find<ConnectionController>()
                          .openSystemVpnSettings();
                    }
                  },
                );
              }),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  servers.loadServers();
                  Navigator.of(context).pop();
                },
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(AppStrings.refreshServers),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.neon,
                  foregroundColor: AppColors.onNeon,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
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

class _SheetSection extends StatelessWidget {
  const _SheetSection(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 4),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          color: AppColors.muted,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _ProtocolChip extends StatelessWidget {
  const _ProtocolChip(this.label, this.value, this.current, this.onSelected);

  final String label;
  final VpnProtocol value;
  final VpnProtocol current;
  final ValueChanged<VpnProtocol> onSelected;

  @override
  Widget build(BuildContext context) {
    final selected = value == current;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(value),
      selectedColor: AppColors.neon,
      backgroundColor: AppColors.surfaceLight,
      labelStyle: TextStyle(
        color: selected ? AppColors.onNeon : AppColors.text,
      ),
    );
  }
}
