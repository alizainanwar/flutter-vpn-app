import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../controllers/settings_controller.dart';
import '../controllers/theme_controller.dart';
import '../theme/app_theme.dart';
import 'about_dialog.dart';

/// Side drawer: appearance, connection settings, support and info.
/// Settings are persisted; kill switch and protocol apply when
/// OpenVPN connect lands — nothing here fakes a connection.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  static const _adminEmail = 'zain715741@gmail.com';

  Future<void> _contactAdmin(BuildContext context) async {
    final uri = Uri.parse(
      'mailto:$_adminEmail?subject=${Uri.encodeComponent('VPN App Support')}',
    );
    if (!await launchUrl(uri)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Email the admin: $_adminEmail')),
        );
      }
    }
  }

  Future<void> _shareApp() async {
    await SharePlus.instance.share(
      ShareParams(
        text: 'VPN — free VPN client\n'
            'https://github.com/alizainanwar/flutter-vpn-app',
      ),
    );
  }

  void _showInfoDialog(BuildContext context, String title, String body) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(title, style: TextStyle(color: AppColors.text)),
        content: Text(body, style: TextStyle(color: AppColors.muted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Close', style: TextStyle(color: AppColors.neon)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Get.find<ThemeController>();
    final settings = Get.find<SettingsController>();
    return Obx(() {
      final dark = theme.isDark.value;
      final killSwitch = settings.killSwitch.value;
      final autoConnect = settings.autoConnect.value;
      final protocol = settings.protocol.value;
      final favoritesFirst = settings.favoritesFirst.value;

      return Drawer(
        backgroundColor: AppColors.surface,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 48, 20, 20),
              color: AppColors.surface,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'VPN',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Version 1.0.0',
                    style: TextStyle(color: AppColors.muted),
                  ),
                ],
              ),
            ),
            _sectionTitle('Appearance'),
            SwitchListTile(
              title: Text(
                'Dark theme',
                style: TextStyle(color: AppColors.text),
              ),
              subtitle: Text(
                dark ? 'Dark' : 'Light',
                style: TextStyle(color: AppColors.muted),
              ),
              value: dark,
              activeColor: AppColors.neon,
              onChanged: theme.setDark,
            ),
            _sectionTitle('Connection'),
            SwitchListTile(
              title: Text(
                'Kill switch',
                style: TextStyle(color: AppColors.text),
              ),
              subtitle: Text(
                'Block internet if the VPN drops',
                style: TextStyle(color: AppColors.muted),
              ),
              value: killSwitch,
              activeColor: AppColors.neon,
              onChanged: settings.setKillSwitch,
            ),
            SwitchListTile(
              title: Text(
                'Auto-connect',
                style: TextStyle(color: AppColors.text),
              ),
              subtitle: Text(
                'Connect on app start',
                style: TextStyle(color: AppColors.muted),
              ),
              value: autoConnect,
              activeColor: AppColors.neon,
              onChanged: settings.setAutoConnect,
            ),
            SwitchListTile(
              title: Text(
                'Favorites first',
                style: TextStyle(color: AppColors.text),
              ),
              subtitle: Text(
                'Show favorite servers at the top',
                style: TextStyle(color: AppColors.muted),
              ),
              value: favoritesFirst,
              activeColor: AppColors.neon,
              onChanged: settings.setFavoritesFirst,
            ),
            ListTile(
              title: Text(
                'Protocol',
                style: TextStyle(color: AppColors.text),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _protocolChip(
                    'UDP',
                    VpnProtocol.udp,
                    protocol,
                    settings.setProtocol,
                  ),
                  const SizedBox(width: 8),
                  _protocolChip(
                    'TCP',
                    VpnProtocol.tcp,
                    protocol,
                    settings.setProtocol,
                  ),
                ],
              ),
            ),
            _sectionTitle('Support'),
            ListTile(
              leading: Icon(Icons.email, color: AppColors.neon),
              title: Text(
                'Contact Admin',
                style: TextStyle(color: AppColors.text),
              ),
              subtitle: Text(
                _adminEmail,
                style: TextStyle(color: AppColors.muted),
              ),
              onTap: () => _contactAdmin(context),
            ),
            ListTile(
              leading: Icon(Icons.share, color: AppColors.neon),
              title: Text(
                'Share app',
                style: TextStyle(color: AppColors.text),
              ),
              onTap: _shareApp,
            ),
            _sectionTitle('Info'),
            ListTile(
              leading: Icon(Icons.privacy_tip, color: AppColors.neon),
              title: Text(
                'Privacy Policy',
                style: TextStyle(color: AppColors.text),
              ),
              onTap: () => _showInfoDialog(
                context,
                'Privacy Policy',
                'VPN is a free client for free public servers. The app does '
                'not collect your browsing data. Servers are run by '
                'volunteers, so speed and availability vary. The app only '
                'stores your settings and favorites on your device.',
              ),
            ),
            ListTile(
              leading: Icon(Icons.help, color: AppColors.neon),
              title: Text(
                'Help / FAQ',
                style: TextStyle(color: AppColors.text),
              ),
              onTap: () => _showInfoDialog(
                context,
                'Help / FAQ',
                'Free servers: pick any server from the list — no account '
                'needed.\n\nConnect: the Android and Windows apps connect '
                'with OpenVPN; the web version is a preview only.\n\nStuck? '
                'Contact the admin from the Support section.',
              ),
            ),
            ListTile(
              leading: Icon(Icons.info, color: AppColors.neon),
              title: Text(
                'About',
                style: TextStyle(color: AppColors.text),
              ),
              onTap: () => showVpnAboutDialog(context),
            ),
          ],
        ),
      );
    });
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          color: AppColors.muted,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _protocolChip(
    String label,
    VpnProtocol value,
    VpnProtocol current,
    ValueChanged<VpnProtocol> onSelected,
  ) {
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
