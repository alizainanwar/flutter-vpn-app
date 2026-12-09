import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/nav_controller.dart';
import '../controllers/server_controller.dart';
import '../models/vpn_server.dart';
import '../theme/app_theme.dart';
import '../widgets/about_dialog.dart';
import '../widgets/country_flag.dart';
import '../widgets/server_tile.dart';
import '../widgets/sort_chips.dart';

/// Server list screen, matching the reference design:
/// back + "Server" title + settings, search bar, Countries / Devices /
/// Specialty tabs, "Free use for you" and "Pro Server use" sections.
class ServerListScreen extends StatelessWidget {
  const ServerListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ServerController>();
    final nav = Get.find<NavController>();
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _Header(onBack: nav.goHome),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: TextField(
                onChanged: controller.setSearch,
                style: const TextStyle(color: AppColors.text),
                decoration: InputDecoration(
                  hintText: 'Search…',
                  hintStyle: const TextStyle(color: AppColors.muted),
                  prefixIcon: const Icon(Icons.search, color: AppColors.muted),
                  suffixIcon: IconButton(
                    onPressed: () =>
                        ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content:
                            Text('Voice search is not available yet.'),
                        backgroundColor: AppColors.surface,
                      ),
                    ),
                    icon: const Icon(Icons.mic, color: AppColors.muted),
                  ),
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Obx(() {
              final tab = nav.serverTab.value;
              return _Tabs(
                selected: tab,
                onSelected: nav.setServerTab,
              );
            }),
            const SizedBox(height: 12),
            Expanded(
              child: Obx(() {
                final tab = nav.serverTab.value;
                switch (tab) {
                  case ServerTab.countries:
                    return _CountriesTab(controller: controller);
                  case ServerTab.devices:
                    return const _EmptyTab(
                      icon: Icons.devices,
                      title: 'No devices linked yet',
                      message:
                          'Link a device when you connect — coming on Day 2.',
                    );
                  case ServerTab.specialty:
                    return const _EmptyTab(
                      icon: Icons.star_border,
                      title: 'No specialty servers',
                      message:
                          'Specialty servers are not in the free VPNGate list.',
                    );
                }
              }),
            ),
          ],
        ),
      ),
    );
  }

}

/// Server detail dialog, shared by the list tiles.
void showServerDetail(BuildContext context, VpnServer server) {
  final controller = Get.find<ServerController>();
  final nav = Get.find<NavController>();
  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: Row(
        children: [
          CountryFlag(countryCode: server.countryCode, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              server.country,
              style: const TextStyle(color: AppColors.text),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DetailRow('Hostname', server.hostname),
          _DetailRow('IP', server.ip),
          _DetailRow('Ping', '${server.ping} ms'),
          _DetailRow('Speed', server.speedText),
          _DetailRow('Sessions', '${server.sessions}'),
          _DetailRow('Uptime', server.uptimeText),
          const SizedBox(height: 12),
          const Text(
            'Connect comes on Day 2.',
            style: TextStyle(color: AppColors.muted),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(
            'Close',
            style: TextStyle(color: AppColors.muted),
          ),
        ),
        ElevatedButton(
          onPressed: () {
            controller.selectServer(server);
            Navigator.of(context).pop();
            nav.goHome();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.neon,
            foregroundColor: AppColors.onNeon,
          ),
          child: const Text('Set as current'),
        ),
      ],
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back, color: AppColors.text),
          ),
          const Expanded(
            child: Text(
              'Server',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.text,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            onPressed: () => showVpnAboutDialog(context),
            icon: const Icon(Icons.settings, color: AppColors.text),
          ),
        ],
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.selected, required this.onSelected});

  final ServerTab selected;
  final ValueChanged<ServerTab> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: ServerTab.values.map((tab) {
          final isSelected = tab == selected;
          final label = switch (tab) {
            ServerTab.countries => 'Countries',
            ServerTab.devices => 'Devices',
            ServerTab.specialty => 'Specialty',
          };
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onSelected(tab),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.neon
                      : AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    color: isSelected
                        ? AppColors.onNeon
                        : AppColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _CountriesTab extends StatelessWidget {
  const _CountriesTab({required this.controller});

  final ServerController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Obx(() {
          final sort = controller.sort.value;
          return SortChips(
            selected: sort,
            onSelected: controller.setSort,
          );
        }),
        const SizedBox(height: 12),
        Expanded(
          child: Obx(() {
            final isLoading = controller.isLoading.value;
            final error = controller.errorMessage.value;
            final servers = controller.visibleServers;
            final favorites = controller.favorites.toSet();
            final favoritesOnly = controller.showFavoritesOnly.value;

            if (isLoading && servers.isEmpty) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.neon),
              );
            }
            if (error.isNotEmpty && servers.isEmpty) {
              return _ErrorView(
                message: error,
                onRetry: controller.loadServers,
              );
            }
            if (servers.isEmpty) {
              return Center(
                child: Text(
                  favoritesOnly
                      ? 'No favorites yet — tap the star on a server.'
                      : 'No servers match your search.',
                  style: const TextStyle(color: AppColors.muted),
                ),
              );
            }
            return RefreshIndicator(
              onRefresh: controller.loadServers,
              color: AppColors.neon,
              backgroundColor: AppColors.surface,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  if (favoritesOnly)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: _FavoritesBanner(
                          onClear: () => controller.showFavoritesOnly.value =
                              false,
                        ),
                      ),
                    ),
                  const SliverToBoxAdapter(
                    child: _SectionHeader('Free use for you'),
                  ),
                  SliverList.builder(
                    itemCount: servers.length,
                    itemBuilder: (context, index) {
                      final server = servers[index];
                      return ServerTile(
                        server: server,
                        isFavorite: favorites.contains(server.hostname),
                        onFavorite: () =>
                            controller.toggleFavorite(server.hostname),
                        onTap: () => _showDetail(context, server),
                      );
                    },
                  ),
                  const SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionHeader('Pro Server use'),
                        _ProCard(),
                        SizedBox(height: 24),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ],
    );
  }

  void _showDetail(BuildContext context, VpnServer server) =>
      showServerDetail(context, server);
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.muted,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _FavoritesBanner extends StatelessWidget {
  const _FavoritesBanner({required this.onClear});

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.star, size: 16, color: AppColors.star),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Favorites only',
              style: TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          GestureDetector(
            onTap: onClear,
            child: const Icon(Icons.close, size: 18, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _ProCard extends StatelessWidget {
  const _ProCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        children: [
          Icon(Icons.lock, color: AppColors.muted),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Pro servers need a subscription and are not part of the free VPNGate list.',
              style: TextStyle(color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyTab extends StatelessWidget {
  const _EmptyTab({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.muted),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.muted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: AppColors.text),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48, color: AppColors.muted),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.text),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.neon,
                foregroundColor: AppColors.onNeon,
              ),
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
