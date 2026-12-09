import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../controllers/connection_controller.dart';
import '../controllers/language_controller.dart';
import '../controllers/settings_controller.dart';
import '../controllers/theme_controller.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import 'about_dialog.dart';

/// Side drawer: appearance, connection settings, support and info.
/// Settings are persisted. Kill switch is an Android system setting
/// ("Block connections without VPN") — the tile below opens it.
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
          SnackBar(content: Text(AppStrings.emailAdmin(_adminEmail))),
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
            child: Text(AppStrings.close,
                style: TextStyle(color: AppColors.neon)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Get.find<ThemeController>();
    final settings = Get.find<SettingsController>();
    // Guarded: older tests pump the drawer without a LanguageController.
    final language = Get.isRegistered<LanguageController>()
        ? Get.find<LanguageController>()
        : null;
    return Obx(() {
      final dark = theme.isDark.value;
      final lang = language?.language.value;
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
            _sectionTitle(AppStrings.appearance),
            SwitchListTile(
              title: Text(
                AppStrings.darkTheme,
                style: TextStyle(color: AppColors.text),
              ),
              subtitle: Text(
                dark ? AppStrings.dark : AppStrings.light,
                style: TextStyle(color: AppColors.muted),
              ),
              value: dark,
              activeColor: AppColors.neon,
              onChanged: theme.setDark,
            ),
            _sectionTitle(AppStrings.language),
            ListTile(
              leading: Icon(Icons.language, color: AppColors.neon),
              title: Text(
                'English',
                style: TextStyle(color: AppColors.text),
              ),
              trailing: lang == LanguageController.english
                  ? Icon(Icons.check, color: AppColors.neon)
                  : null,
              onTap: () =>
                  language?.setLanguage(LanguageController.english),
            ),
            ListTile(
              leading: Icon(Icons.language, color: AppColors.neon),
              title: Text(
                'اردو',
                style: TextStyle(color: AppColors.text),
              ),
              trailing: lang == LanguageController.urdu
                  ? Icon(Icons.check, color: AppColors.neon)
                  : null,
              onTap: () => language?.setLanguage(LanguageController.urdu),
            ),
            _sectionTitle(AppStrings.connection),
            SwitchListTile(
              title: Text(
                AppStrings.killSwitch,
                style: TextStyle(color: AppColors.text),
              ),
              subtitle: Text(
                AppStrings.killSwitchSub,
                style: TextStyle(color: AppColors.muted),
              ),
              value: killSwitch,
              activeColor: AppColors.neon,
              onChanged: settings.setKillSwitch,
            ),
            // Kill switch lives in the Android system settings, so
            // offer to open that screen (Android only).
            if (killSwitch &&
                defaultTargetPlatform == TargetPlatform.android)
              ListTile(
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
              ),
            SwitchListTile(
              title: Text(
                AppStrings.autoConnect,
                style: TextStyle(color: AppColors.text),
              ),
              subtitle: Text(
                AppStrings.autoConnectSub,
                style: TextStyle(color: AppColors.muted),
              ),
              value: autoConnect,
              activeColor: AppColors.neon,
              onChanged: settings.setAutoConnect,
            ),
            SwitchListTile(
              title: Text(
                AppStrings.favoritesFirst,
                style: TextStyle(color: AppColors.text),
              ),
              subtitle: Text(
                AppStrings.favoritesFirstSub,
                style: TextStyle(color: AppColors.muted),
              ),
              value: favoritesFirst,
              activeColor: AppColors.neon,
              onChanged: settings.setFavoritesFirst,
            ),
            ListTile(
              title: Text(
                AppStrings.protocol,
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
            _sectionTitle(AppStrings.support),
            ListTile(
              leading: Icon(Icons.email, color: AppColors.neon),
              title: Text(
                AppStrings.contactAdmin,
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
                AppStrings.shareApp,
                style: TextStyle(color: AppColors.text),
              ),
              onTap: _shareApp,
            ),
            _sectionTitle(AppStrings.info),
            ListTile(
              leading: Icon(Icons.privacy_tip, color: AppColors.neon),
              title: Text(
                AppStrings.privacyPolicy,
                style: TextStyle(color: AppColors.text),
              ),
              onTap: () => _showInfoDialog(
                context,
                AppStrings.privacyPolicy,
                AppStrings.privacyBody,
              ),
            ),
            ListTile(
              leading: Icon(Icons.help, color: AppColors.neon),
              title: Text(
                AppStrings.helpFaq,
                style: TextStyle(color: AppColors.text),
              ),
              onTap: () => _showInfoDialog(
                context,
                AppStrings.helpFaq,
                AppStrings.helpBody,
              ),
            ),
            ListTile(
              leading: Icon(Icons.info, color: AppColors.neon),
              title: Text(
                AppStrings.about,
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
