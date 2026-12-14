import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/nav_controller.dart';
import '../controllers/server_controller.dart';
import '../models/vpn_server.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../services/voice_search.dart';
import 'server_detail_screen.dart';
import '../widgets/server_settings_sheet.dart';
import '../widgets/server_tile.dart';
import '../widgets/sort_chips.dart';

/// Server list screen, matching the reference design:
/// back + "Server" title + settings, search bar, Countries / 1GB+ /
/// Specialty tabs, "Free use for you" section.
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
              return _Tabs(selected: tab, onSelected: nav.setServerTab);
            }),
            const SizedBox(height: 12),
            Expanded(
              child: Obx(() {
                final tab = nav.serverTab.value;
                switch (tab) {
                  case ServerTab.countries:
                    return _CountriesTab(controller: controller);
                  case ServerTab.gigabit:
                    return _CuratedTab(
                      controller: controller,
                      header: AppStrings.fasterThanGigabit,
                      serversOf: (c) => c.gigabitServers,
                      emptyMessage: AppStrings.noGigabitServers,
                    );
                  case ServerTab.specialty:
                    return _CuratedTab(
                      controller: controller,
                      header: AppStrings.bestInEachCountry,
                      serversOf: (c) => c.bestServerPerCountry,
                      emptyMessage: AppStrings.noServersMatch,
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

/// Opens the full-screen server details, shared by the list tiles.
void showServerDetail(BuildContext context, VpnServer server) {
  Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => ServerDetailScreen(server: server)));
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

  VoiceSearchService get _voiceService => Get.isRegistered<VoiceSearchService>()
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
          hintText: _listening ? AppStrings.listening : AppStrings.searchHint,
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
            ServerTab.gigabit => AppStrings.gigabit,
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
                  color: isSelected ? AppColors.neon : AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    color: isSelected ? AppColors.onNeon : AppColors.muted,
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

/// List picker chips: All / List 1 / List 2 / List 3, with server
/// counts. The server lists stay separate here; Specialty and
/// 1GB+ still mix all of them.
class _SourceChips extends StatelessWidget {
  const _SourceChips({
    required this.selected,
    required this.list1Count,
    required this.list2Count,
    required this.list3Count,
    required this.onSelected,
  });

  final int selected;
  final int list1Count;
  final int list2Count;
  final int list3Count;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final options = <(int, String)>[
      (0, AppStrings.allLists),
      (1, '${AppStrings.list1} ($list1Count)'),
      (2, '${AppStrings.list2} ($list2Count)'),
      (3, '${AppStrings.list3} ($list3Count)'),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: options.map((option) {
          final isSelected = option.$1 == selected;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(option.$2),
              visualDensity: VisualDensity.compact,
              selected: isSelected,
              selectedColor: AppColors.neon,
              backgroundColor: AppColors.surface,
              side: BorderSide.none,
              shape: const StadiumBorder(),
              labelStyle: TextStyle(
                color: isSelected ? AppColors.onNeon : AppColors.muted,
                fontWeight: FontWeight.w600,
              ),
              onSelected: (_) => onSelected(option.$1),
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
          final filter = controller.sourceFilter.value;
          // Read counts inside Obx so chips update when lists load.
          final list1Count = controller.countForSource(1);
          final list2Count = controller.countForSource(2);
          final list3Count = controller.countForSource(3);
          return _SourceChips(
            selected: filter,
            list1Count: list1Count,
            list2Count: list2Count,
            list3Count: list3Count,
            onSelected: controller.setSourceFilter,
          );
        }),
        const SizedBox(height: 6),
        Obx(() {
          final sort = controller.sort.value;
          return SortChips(selected: sort, onSelected: controller.setSort);
        }),
        const SizedBox(height: 12),
        Expanded(
          child: Obx(() {
            final isLoading = controller.isLoading.value;
            final error = controller.errorMessage.value;
            final servers = controller.countriesServers;
            final sourceFilter = controller.sourceFilter.value;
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
                      : sourceFilter != 0 &&
                            controller.searchQuery.value.isEmpty
                      ? AppStrings.noServersInList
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
                    child: _SectionHeader(switch (sourceFilter) {
                      1 => AppStrings.list1,
                      2 => AppStrings.list2,
                      3 => AppStrings.list3,
                      _ => AppStrings.freeUseForYou,
                    }),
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
                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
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

/// Curated list tab shared by Specialty (best server per country,
/// fastest first) and 1GB+ (servers faster than 1 Gbps). Same
/// tiles and detail dialog as Countries, no sort chips.
class _CuratedTab extends StatelessWidget {
  const _CuratedTab({
    required this.controller,
    required this.header,
    required this.serversOf,
    required this.emptyMessage,
  });

  final ServerController controller;
  final String header;
  final List<VpnServer> Function(ServerController) serversOf;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isLoading = controller.isLoading.value;
      final error = controller.errorMessage.value;
      final servers = serversOf(controller);
      final favorites = controller.favorites.toSet();
      final favoritesOnly = controller.showFavoritesOnly.value;

      if (isLoading && servers.isEmpty) {
        return Center(child: CircularProgressIndicator(color: AppColors.neon));
      }
      if (error.isNotEmpty && servers.isEmpty) {
        return _ErrorView(message: error, onRetry: controller.loadServers);
      }
      if (servers.isEmpty) {
        return Center(
          child: Text(
            favoritesOnly ? AppStrings.noFavoritesYet : emptyMessage,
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
                    onClear: () => controller.showFavoritesOnly.value = false,
                  ),
                ),
              ),
            SliverToBoxAdapter(child: _SectionHeader(header)),
            SliverList.builder(
              itemCount: servers.length,
              itemBuilder: (context, index) {
                final server = servers[index];
                return ServerTile(
                  server: server,
                  isFavorite: favorites.contains(server.hostname),
                  onFavorite: () => controller.toggleFavorite(server.hostname),
                  onTap: () => _showDetail(context, server),
                );
              },
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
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
