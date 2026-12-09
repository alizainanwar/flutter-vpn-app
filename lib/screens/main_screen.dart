import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/nav_controller.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';
import 'server_list_screen.dart';

/// App shell: Home and Server tabs with a pill bottom navigation,
/// matching the reference design.
class MainScreen extends StatelessWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final nav = Get.find<NavController>();
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Obx(() {
        final tab = nav.currentTab.value;
        return tab == 0 ? const HomeScreen() : const ServerListScreen();
      }),
      bottomNavigationBar: Obx(() {
        final tab = nav.currentTab.value;
        return _BottomNav(currentTab: tab, onTap: nav.goTab);
      }),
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
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _NavItem(
            icon: Icons.home,
            label: 'Home',
            selected: currentTab == 0,
            onTap: () => onTap(0),
          ),
          _NavItem(
            icon: Icons.dns,
            label: 'Servers',
            selected: currentTab == 1,
            onTap: () => onTap(1),
          ),
          _NavItem(
            icon: Icons.star,
            label: 'Favorites',
            selected: currentTab == 2,
            onTap: () => onTap(2),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (selected) {
      return GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.neon,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: AppColors.onNeon),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.onNeon,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return IconButton(
      onPressed: onTap,
      icon: Icon(icon, color: AppColors.muted),
      tooltip: label,
    );
  }
}
