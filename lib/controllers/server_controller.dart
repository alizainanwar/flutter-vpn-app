import 'dart:async';

import 'package:get/get.dart';

import '../controllers/settings_controller.dart';
import '../models/vpn_server.dart';
import '../services/country_cache_store.dart';
import '../services/favorites_store.dart';
import '../services/list3_service.dart';
import '../services/vpnbook_service.dart';
import '../services/vpngate_service.dart';

enum ServerSort { fastest, lowestPing, name }

class ServerController extends GetxController {
  ServerController({
    VpnGateService? service,
    VpnBookService? vpnBookService,
    List3Service? list3Service,
    FavoritesStore? favoritesStore,
    CountryCacheStore? countryCacheStore,
    SettingsController? settings,
  }) : _service = service ?? VpnGateService(),
       _vpnBookService = vpnBookService ?? VpnBookService(),
       _list3Service = list3Service ?? List3Service(),
       _favoritesStore = favoritesStore ?? GetStorageFavoritesStore(),
       _countryCacheStore =
           countryCacheStore ?? GetStorageCountryCacheStore(),
       _settings = settings;

  final VpnGateService _service;
  final VpnBookService _vpnBookService;
  final List3Service _list3Service;
  final FavoritesStore _favoritesStore;
  final CountryCacheStore _countryCacheStore;

  /// Last best server seen per country, so a country that drops
  /// off the live volunteer list (e.g. Belarus) stays listed
  /// instead of vanishing from Specialty.
  List<VpnServer> _cachedCountries = const [];

  /// Null in tests that do not wire settings; favorites-first is off then.
  final SettingsController? _settings;

  final servers = <VpnServer>[].obs;
  final isLoading = false.obs;
  final errorMessage = ''.obs;
  final searchQuery = ''.obs;
  final sort = ServerSort.fastest.obs;
  final favorites = <String>{}.obs;
  final showFavoritesOnly = false.obs;

  /// Which server list the Countries tab shows: 0 = all lists,
  /// 1/2/3 = only that list. Specialty and 1GB+ always mix all
  /// lists (best of the best).
  final sourceFilter = 0.obs;

  void setSourceFilter(int value) => sourceFilter.value = value;

  int countForSource(int source) =>
      servers.where((s) => s.source == source).length;

  /// Server the Home screen shows as current. Null until one is picked;
  /// [currentServer] falls back to the first visible server.
  final selectedServer = Rxn<VpnServer>();

  @override
  void onInit() {
    super.onInit();
    favorites.addAll(_favoritesStore.load());
    _cachedCountries = _countryCacheStore.load();
    loadServers();
  }

  /// Loads all three server sources side by side and publishes
  /// each list as soon as it lands, so a slow source never holds
  /// up the main list. Cached last-seen countries fill in for any
  /// country missing from the live lists. The error shows only
  /// when nothing loaded at all.
  Future<void> loadServers() async {
    isLoading.value = true;
    errorMessage.value = '';
    List<VpnServer>? main;
    List<VpnServer>? extra;
    List<VpnServer>? third;
    Object? mainError;

    void publish() {
      final live = [...?main, ...?extra, ...?third];
      final liveCountries = live.map((s) => s.countryCode).toSet();
      final combined = [
        ...live,
        ..._cachedCountries.where(
          (s) => !liveCountries.contains(s.countryCode),
        ),
      ];
      if (combined.isEmpty) return;
      servers.assignAll(combined);
      final selected = selectedServer.value;
      if (selected != null &&
          !combined.any((s) => s.hostname == selected.hostname)) {
        selectedServer.value = null;
      }
    }

    // Show last-seen countries immediately while the live lists load.
    publish();

    final mainFuture = _service
        .fetchServers()
        .then((list) {
          main = list;
          _rememberCountries(list);
          publish();
        })
        .catchError((Object e) {
          mainError = e;
        });
    // The second and third sources never error the screen: they
    // just add their servers when they can.
    final extraFuture = _vpnBookService
        .fetchServers()
        .then((list) {
          extra = list;
          publish();
        })
        .catchError((_) {});
    final thirdFuture = _list3Service
        .fetchServers()
        .then((list) {
          third = list;
          publish();
        })
        .catchError((_) {});

    await Future.wait([mainFuture, extraFuture, thirdFuture]);
    if (servers.isEmpty) {
      errorMessage.value = mainError != null
          ? 'Could not load servers. Check your internet and try again.'
          : 'No servers found right now. Try again.';
    }
    isLoading.value = false;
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
  List<VpnServer> get visibleServers => _visible();

  /// Countries tab list: same as [visibleServers] but narrowed to
  /// the selected List 1 / List 2 filter. The source filter runs
  /// before the A–Z best-per-country pick, so a country present in
  /// both lists still shows its best server from the chosen list.
  List<VpnServer> get countriesServers =>
      _visible(source: sourceFilter.value);

  List<VpnServer> _visible({int source = 0}) {
    final query = searchQuery.value.toLowerCase();
    var filtered = servers
        .where((s) => source == 0 || s.source == source)
        .where(
          (s) =>
              query.isEmpty ||
              s.country.toLowerCase().contains(query) ||
              s.countryCode.toLowerCase().contains(query) ||
              s.hostname.toLowerCase().contains(query) ||
              s.ip.contains(query),
        )
        .toList();

    if (showFavoritesOnly.value) {
      filtered = filtered
          .where((s) => favorites.contains(s.hostname))
          .toList();
    }

    // Country A–Z is a country list, not a server dump: one row
    // per country (its best server), alphabetical. With every
    // server shown, dozens of Japan/Korea rows bury the other
    // countries and they look missing. Favorites view keeps every
    // favorite, so nothing the user starred is hidden there.
    if (sort.value == ServerSort.name && !showFavoritesOnly.value) {
      filtered = _bestPerCountry(filtered);
    }

    switch (sort.value) {
      case ServerSort.fastest:
        filtered.sort((a, b) => b.speedBps.compareTo(a.speedBps));
        break;
      case ServerSort.lowestPing:
        // Unknown ping (0) sorts last, not first.
        filtered.sort(
          (a, b) => _pingRank(a.ping).compareTo(_pingRank(b.ping)),
        );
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
  /// ping on a tie. Ordered fastest first, so Specialty is the
  /// best-of-the-best showcase; unknown-speed countries (second
  /// source) follow in A–Z. Every country is present — for finding
  /// a specific country, the A–Z sort lists one row per country.
  /// Built from the visible (searched/filtered) list.
  List<VpnServer> get bestServerPerCountry {
    final list = _bestPerCountry(visibleServers);
    list.sort((a, b) {
      final bySpeed = b.speedBps.compareTo(a.speedBps);
      if (bySpeed != 0) return bySpeed;
      return a.country.compareTo(b.country);
    });
    return list;
  }

  /// Servers faster than 1 Gbps, fastest first — the 1GB+ tab.
  /// Built from the visible (searched/filtered) list.
  List<VpnServer> get gigabitServers {
    final list = visibleServers
        .where((s) => s.speedBps > 1000000000)
        .toList();
    list.sort((a, b) => b.speedBps.compareTo(a.speedBps));
    return list;
  }

  /// Saves the best no-login server per country from a fresh live
  /// list over the cache, keeping cached countries the live list
  /// no longer has. Fire-and-forget: a cache write must never
  /// break loading.
  void _rememberCountries(List<VpnServer> live) {
    final byCountry = <String, VpnServer>{
      for (final s in _cachedCountries) s.countryCode: s,
    };
    for (final s in _bestPerCountry(
      live.where((s) => s.username == null).toList(),
    )) {
      byCountry[s.countryCode] = s;
    }
    _cachedCountries = byCountry.values.toList();
    unawaited(
      _countryCacheStore.save(_cachedCountries).catchError((_) {}),
    );
  }

  List<VpnServer> _bestPerCountry(List<VpnServer> servers) {
    final best = <String, VpnServer>{};
    for (final server in servers) {
      final current = best[server.countryCode];
      if (current == null ||
          server.speedBps > current.speedBps ||
          (server.speedBps == current.speedBps &&
              _pingRank(server.ping) < _pingRank(current.ping))) {
        best[server.countryCode] = server;
      }
    }
    return best.values.toList();
  }

  /// Unknown ping (0) ranks behind every measured ping.
  static int _pingRank(int ping) => ping > 0 ? ping : 1 << 30;
}
