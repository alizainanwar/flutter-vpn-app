import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/nav_controller.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';
import 'home_screen.dart';
import 'server_list_screen.dart';

/// App shell: Home and Server tabs with a pill bottom navigation,
/// matching the reference design.
class MainScreen extends StatelessWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final nav = Get.find<NavController>();
    // Scaffolds use Theme.of(context) for the background, so a theme
    // change reaches them even without a rebuild — but the screens must
    // NOT be const, or the const subtrees would be reused with old
    // colors. Language changes rebuild the shell from the Obx in
    // VpnApp (main.dart), which wraps the whole app.
    return Scaffold(
      key: nav.scaffoldKey,
      drawer: const AppDrawer(),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Obx(() {
        final tab = nav.currentTab.value;
        return tab == 0 ? HomeScreen() : ServerListScreen();
      }),
      // SafeArea lifts the bar above the Android system navigation bar.
      // Without it the app draws edge-to-edge and the system bar covers
      // the lower half of the pill bar on phones with 3-button nav.
      bottomNavigationBar: SafeArea(
        child: Obx(() {
          final tab = nav.currentTab.value;
          return _BottomNav(currentTab: tab, onTap: nav.goTab);
        }),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.currentTab, required this.onTap});

  final int currentTab;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
      ),
      // Fixed height: the Center widgets inside must not expand the bar.
      child: SizedBox(
        height: 40,
        child: Row(
          children: [
            Expanded(
              child: Center(
                child: _NavItem(
                  key: const ValueKey('nav_home'),
                  icon: Icons.home,
                  label: AppStrings.home,
                  selected: currentTab == 0,
                  onTap: () => onTap(0),
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: _NavItem(
                  key: const ValueKey('nav_servers'),
                  icon: Icons.dns,
                  label: AppStrings.servers,
                  selected: currentTab == 1,
                  onTap: () => onTap(1),
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: _NavItem(
                  key: const ValueKey('nav_favorites'),
                  icon: Icons.star,
                  label: AppStrings.favorites,
                  selected: currentTab == 2,
                  onTap: () => onTap(2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  // Every tab gets the same fixed-size box (max 104 wide, 40 tall) in
  // its own equal slot, so switching tabs only changes the colour and
  // label inside the tapped box — the other tabs never move.
  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: GestureDetector(
        onTap: onTap,
        child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 104),
        child: Container(
          width: double.infinity,
          height: 40,
          decoration: BoxDecoration(
            color: selected ? AppColors.neon : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 20,
                color: selected ? AppColors.onNeon : AppColors.muted,
              ),
              if (selected) ...[
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.onNeon,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        ),
      ),
    );
  }
}
