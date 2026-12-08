import 'package:get_storage/get_storage.dart';

/// Stores favorite server hostnames. Small wrapper so the controller
/// can be tested with an in-memory store instead of GetStorage.
abstract class FavoritesStore {
  Set<String> load();
  Future<void> save(Set<String> ids);
}

class GetStorageFavoritesStore implements FavoritesStore {
  GetStorageFavoritesStore([GetStorage? box])
    : _box = box ?? GetStorage('vpn_favorites');

  static const String _key = 'favorites';
  final GetStorage _box;

  @override
  Set<String> load() {
    final raw = _box.read<List>(_key);
    if (raw == null) return <String>{};
    return raw.map((e) => e.toString()).toSet();
  }

  @override
  Future<void> save(Set<String> ids) => _box.write(_key, ids.toList());
}

class MemoryFavoritesStore implements FavoritesStore {
  Set<String> _ids = <String>{};

  @override
  Set<String> load() => Set<String>.from(_ids);

  @override
  Future<void> save(Set<String> ids) async {
    _ids = Set<String>.from(ids);
  }
}
