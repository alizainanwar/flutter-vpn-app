import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/connection_controller.dart';
import '../controllers/nav_controller.dart';
import '../controllers/server_controller.dart';
import '../models/vpn_server.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../services/voice_search.dart';
import '../widgets/country_flag.dart';
import '../widgets/server_settings_sheet.dart';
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
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            _Header(onBack: nav.goHome),
            _SearchBar(controller: controller),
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
                    return _EmptyTab(
                      icon: Icons.devices,
                      title: AppStrings.noDevicesYet,
                      message: AppStrings.linkDeviceMessage,
                    );
                  case ServerTab.specialty:
                    return _SpecialtyTab(controller: controller);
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
              style: TextStyle(color: AppColors.text),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DetailRow(AppStrings.ip, server.ip),
          _DetailRow(AppStrings.ping, server.pingText),
          _DetailRow(AppStrings.speed, server.speedText),
          _DetailRow(
            AppStrings.sessions,
            server.sessions > 0 ? '${server.sessions}' : '—',
          ),
          _DetailRow(AppStrings.uptime, server.uptimeText),
          const SizedBox(height: 12),
          Text(
            AppStrings.tapToConnect,
            style: TextStyle(color: AppColors.muted),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            AppStrings.close,
            style: TextStyle(color: AppColors.muted),
          ),
        ),
        ElevatedButton(
          onPressed: () {
            controller.selectServer(server);
            Navigator.of(context).pop();
            nav.goHome();
            // Already on a tunnel: switch to the new server right
            // away instead of making the user tap power twice
            // (disconnect, then connect).
            if (Get.isRegistered<ConnectionController>()) {
              final connection = Get.find<ConnectionController>();
              if (connection.isConnected || connection.isConnecting) {
                unawaited(connection.connect(server));
              }
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.neon,
            foregroundColor: AppColors.onNeon,
          ),
          child: Text(AppStrings.setAsCurrent),
        ),
      ],
    ),
  );
}

/// Search field with a working mic: tap it, say a country name,
/// and the list filters to what was heard. Tapping again stops it.
/// The heard words show in the field as they arrive.
class _SearchBar extends StatefulWidget {
  const _SearchBar({required this.controller});

  final ServerController controller;

  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<_SearchBar> {
  late final TextEditingController _textController;
  var _listening = false;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController();
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  VoiceSearchService get _voiceService =>
      Get.isRegistered<VoiceSearchService>()
          ? Get.find<VoiceSearchService>()
          : VoiceSearchService();

  Future<void> _toggleVoice() async {
    if (_listening) {
      await _voiceService.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    final ready = await _voiceService.initialize();
    if (!ready) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.voiceSearchNotAvailable),
          backgroundColor: AppColors.surface,
        ),
      );
      return;
    }
    setState(() => _listening = true);
    await _voiceService.listen(
      onResult: (words) {
        if (!mounted) return;
        _textController.value = TextEditingValue(
          text: words,
          selection: TextSelection.collapsed(offset: words.length),
        );
        widget.controller.setSearchDebounced(words);
      },
      onDone: () {
        if (mounted) setState(() => _listening = false);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: TextField(
        controller: _textController,
        onChanged: widget.controller.setSearchDebounced,
        style: TextStyle(color: AppColors.text),
        decoration: InputDecoration(
          hintText:
              _listening ? AppStrings.listening : AppStrings.searchHint,
          hintStyle: TextStyle(color: AppColors.muted),
          prefixIcon: Icon(Icons.search, color: AppColors.muted),
          suffixIcon: IconButton(
            onPressed: _toggleVoice,
            icon: Icon(
              _listening ? Icons.mic_off : Icons.mic,
              color: _listening ? AppColors.danger : AppColors.muted,
            ),
          ),
          filled: true,
          fillColor: AppColors.surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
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
            icon: Icon(Icons.arrow_back, color: AppColors.text),
          ),
          Expanded(
            child: Text(
              AppStrings.server,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.text,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            onPressed: () => showServerSettingsSheet(context),
            icon: Icon(Icons.settings, color: AppColors.text),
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
    // Horizontal scroll: the three tabs do not fit side by side on
    // narrow phones (320 px), so they scroll instead of overflowing.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: ServerTab.values.map((tab) {
          final isSelected = tab == selected;
          final label = switch (tab) {
            ServerTab.countries => AppStrings.countries,
            ServerTab.devices => AppStrings.devices,
            ServerTab.specialty => AppStrings.specialty,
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
              return Center(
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
                      ? AppStrings.noFavoritesYet
                      : AppStrings.noServersMatch,
                  style: TextStyle(color: AppColors.muted),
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
                  SliverToBoxAdapter(
                    child: _SectionHeader(AppStrings.freeUseForYou),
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
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionHeader(AppStrings.proServerUse),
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

/// Specialty tab: one server per country — the best one. Same tiles
/// and detail dialog as Countries, no sort chips (the ranking is the
/// sort: fastest first).
class _SpecialtyTab extends StatelessWidget {
  const _SpecialtyTab({required this.controller});

  final ServerController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isLoading = controller.isLoading.value;
      final error = controller.errorMessage.value;
      final servers = controller.bestServerPerCountry;
      final favorites = controller.favorites.toSet();
      final favoritesOnly = controller.showFavoritesOnly.value;

      if (isLoading && servers.isEmpty) {
        return Center(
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
                ? AppStrings.noFavoritesYet
                : AppStrings.noServersMatch,
            style: TextStyle(color: AppColors.muted),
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
                    onClear: () =>
                        controller.showFavoritesOnly.value = false,
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: _SectionHeader(AppStrings.bestInEachCountry),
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
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionHeader(AppStrings.proServerUse),
                  _ProCard(),
                  SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      );
    });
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
        style: TextStyle(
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
          Expanded(
            child: Text(
              AppStrings.favoritesOnly,
              style: TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          GestureDetector(
            onTap: onClear,
            child: Icon(Icons.close, size: 18, color: AppColors.muted),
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
      child: Row(
        children: [
          Icon(Icons.lock, color: AppColors.muted),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              AppStrings.proCard,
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
              style: TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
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
              style: TextStyle(color: AppColors.muted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: AppColors.text),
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
            Icon(Icons.cloud_off, size: 48, color: AppColors.muted),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.text),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.neon,
                foregroundColor: AppColors.onNeon,
              ),
              child: Text(AppStrings.tryAgain),
            ),
          ],
        ),
      ),
    );
  }
}
