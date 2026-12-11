import 'dart:convert';

import 'package:get_storage/get_storage.dart';

import '../models/vpn_server.dart';

/// Remembers the best server seen for each country.
///
/// The main list is volunteer-run: a whole country (e.g. Belarus)
/// can vanish from it between loads, and then it vanishes from
/// Specialty too. The cache keeps the last best server per country
/// so the country stays listed — the server often still answers
/// after leaving the list. A fresher live server for the country
/// always replaces the cached one.
///
/// Only no-login servers are cached: a cached login password
/// would go stale when the provider rotates it.
abstract class CountryCacheStore {
  List<VpnServer> load();
  Future<void> save(List<VpnServer> servers);
}

class GetStorageCountryCacheStore implements CountryCacheStore {
  GetStorageCountryCacheStore([GetStorage? box]) : _boxInstance = box;

  static const String _key = 'last_seen_countries';
  GetStorage? _boxInstance;

  /// Lazy so constructing the store touches no platform channels;
  /// init failures (e.g. tests without path_provider) are
  /// swallowed — the cache simply stays empty.
  GetStorage get _box {
    final box = _boxInstance ??= GetStorage();
    box.initStorage.catchError((_) => false);
    return box;
  }

  @override
  List<VpnServer> load() {
    try {
      final raw = _box.read<String>(_key);
      if (raw == null) return const [];
      final decoded = jsonDecode(raw) as List;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(VpnServer.fromJson)
          .whereType<VpnServer>()
          .toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> save(List<VpnServer> servers) =>
      _box.write(_key, jsonEncode(servers.map((s) => s.toJson()).toList()));
}

class MemoryCountryCacheStore implements CountryCacheStore {
  MemoryCountryCacheStore([List<VpnServer>? initial])
    : _servers = [...?initial];

  List<VpnServer> _servers;

  @override
  List<VpnServer> load() => List<VpnServer>.from(_servers);

  @override
  Future<void> save(List<VpnServer> servers) async {
    _servers = List<VpnServer>.from(servers);
  }
}
