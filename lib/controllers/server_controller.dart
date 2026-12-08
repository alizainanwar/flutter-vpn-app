import 'package:get/get.dart';

import '../models/vpn_server.dart';
import '../services/favorites_store.dart';
import '../services/vpngate_service.dart';

enum ServerSort { fastest, lowestPing, name }

class ServerController extends GetxController {
  ServerController({
    VpnGateService? service,
    FavoritesStore? favoritesStore,
  }) : _service = service ?? VpnGateService(),
       _favoritesStore = favoritesStore ?? GetStorageFavoritesStore();

  final VpnGateService _service;
  final FavoritesStore _favoritesStore;

  final servers = <VpnServer>[].obs;
  final isLoading = false.obs;
  final errorMessage = ''.obs;
  final searchQuery = ''.obs;
  final sort = ServerSort.fastest.obs;
  final favorites = <String>{}.obs;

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

  void setSort(ServerSort value) => sort.value = value;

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
    final filtered = query.isEmpty
        ? servers.toList()
        : servers.where((s) {
            return s.country.toLowerCase().contains(query) ||
                s.countryCode.toLowerCase().contains(query) ||
                s.hostname.toLowerCase().contains(query) ||
                s.ip.contains(query);
          }).toList();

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
    return filtered;
  }
}
