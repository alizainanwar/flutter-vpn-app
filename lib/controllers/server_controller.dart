import 'dart:async';

import 'package:get/get.dart';

import '../controllers/settings_controller.dart';
import '../models/vpn_server.dart';
import '../services/favorites_store.dart';
import '../services/vpngate_service.dart';

enum ServerSort { fastest, lowestPing, name }

class ServerController extends GetxController {
  ServerController({
    VpnGateService? service,
    FavoritesStore? favoritesStore,
    SettingsController? settings,
  }) : _service = service ?? VpnGateService(),
       _favoritesStore = favoritesStore ?? GetStorageFavoritesStore(),
       _settings = settings;

  final VpnGateService _service;
  final FavoritesStore _favoritesStore;

  /// Null in tests that do not wire settings; favorites-first is off then.
  final SettingsController? _settings;

  final servers = <VpnServer>[].obs;
  final isLoading = false.obs;
  final errorMessage = ''.obs;
  final searchQuery = ''.obs;
  final sort = ServerSort.fastest.obs;
  final favorites = <String>{}.obs;
  final showFavoritesOnly = false.obs;

  /// Server the Home screen shows as current. Null until one is picked;
  /// [currentServer] falls back to the first visible server.
  final selectedServer = Rxn<VpnServer>();

  @override
  void onInit() {
    super.onInit();
    favorites.addAll(_favoritesStore.load());
    loadServers();
  }

  Future<void> loadServers() async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final list = await _service.fetchServers();
      servers.assignAll(list);
      final selected = selectedServer.value;
      if (selected != null &&
          !list.any((s) => s.hostname == selected.hostname)) {
        selectedServer.value = null;
      }
      if (list.isEmpty) {
        errorMessage.value = 'No servers found right now. Try again.';
      }
    } catch (e) {
      errorMessage.value =
          'Could not load servers. Check your internet and try again.';
    } finally {
      isLoading.value = false;
    }
  }

  void setSearch(String value) => searchQuery.value = value.trim();

  Timer? _searchDebounce;

  /// Debounced search for the search field: typing re-filters only
  /// 300 ms after the last keystroke, so the list is not re-laid-out
  /// on every keystroke. [setSearch] stays immediate for direct use.
  void setSearchDebounced(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      setSearch(value);
    });
  }

  void setSort(ServerSort value) => sort.value = value;

  void selectServer(VpnServer server) => selectedServer.value = server;

  /// The server shown on the Home screen: the picked one, or the first
  /// visible server. Null while nothing is loaded.
  VpnServer? get currentServer {
    final selected = selectedServer.value;
    if (selected != null) return selected;
    final visible = visibleServers;
    return visible.isEmpty ? null : visible.first;
  }

  bool isFavorite(String hostname) => favorites.contains(hostname);

  Future<void> toggleFavorite(String hostname) async {
    if (favorites.contains(hostname)) {
      favorites.remove(hostname);
    } else {
      favorites.add(hostname);
    }
    await _favoritesStore.save(favorites);
  }

  /// Servers after search filter and sort — read this in the Obx builder
  /// and pass the plain list down, never read observables inside ListView.
  List<VpnServer> get visibleServers {
    final query = searchQuery.value.toLowerCase();
    var filtered = query.isEmpty
        ? servers.toList()
        : servers.where((s) {
            return s.country.toLowerCase().contains(query) ||
                s.countryCode.toLowerCase().contains(query) ||
                s.hostname.toLowerCase().contains(query) ||
                s.ip.contains(query);
          }).toList();

    if (showFavoritesOnly.value) {
      filtered = filtered
          .where((s) => favorites.contains(s.hostname))
          .toList();
    }

    switch (sort.value) {
      case ServerSort.fastest:
        filtered.sort((a, b) => b.speedBps.compareTo(a.speedBps));
        break;
      case ServerSort.lowestPing:
        filtered.sort((a, b) => a.ping.compareTo(b.ping));
        break;
      case ServerSort.name:
        filtered.sort((a, b) => a.country.compareTo(b.country));
        break;
    }

    if (_settings?.favoritesFirst.value ?? false) {
      final favs = filtered
          .where((s) => favorites.contains(s.hostname))
          .toList();
      final rest = filtered
          .where((s) => !favorites.contains(s.hostname))
          .toList();
      return [...favs, ...rest];
    }
    return filtered;
  }

  /// One server per country: the best one — fastest speed, lowest
  /// ping on a tie. Built from the visible (searched/filtered) list,
  /// fastest country first.
  List<VpnServer> get bestServerPerCountry {
    final best = <String, VpnServer>{};
    for (final server in visibleServers) {
      final current = best[server.countryCode];
      if (current == null ||
          server.speedBps > current.speedBps ||
          (server.speedBps == current.speedBps &&
              server.ping < current.ping)) {
        best[server.countryCode] = server;
      }
    }
    final list = best.values.toList();
    list.sort((a, b) => b.speedBps.compareTo(a.speedBps));
    return list;
  }
}
