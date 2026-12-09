import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

/// Connection preferences, persisted. Stored now; kill switch and
/// protocol apply when OpenVPN connect lands — nothing here fakes a
/// connection.
enum VpnProtocol { udp, tcp }

class SettingsController extends GetxController {
  SettingsController({GetStorage? storage})
      : _storage = storage ?? GetStorage();

  final GetStorage _storage;

  late final RxBool killSwitch =
      (_storage.read<bool>('kill_switch') ?? false).obs;
  late final RxBool autoConnect =
      (_storage.read<bool>('auto_connect') ?? false).obs;
  late final Rx<VpnProtocol> protocol = _protocolFromStored().obs;
  late final RxBool favoritesFirst =
      (_storage.read<bool>('favorites_first') ?? false).obs;

  VpnProtocol _protocolFromStored() {
    final stored = _storage.read<String>('protocol');
    return VpnProtocol.values.firstWhere(
      (p) => p.name == stored,
      orElse: () => VpnProtocol.udp,
    );
  }

  void setKillSwitch(bool value) {
    killSwitch.value = value;
    _storage.write('kill_switch', value);
  }

  void setAutoConnect(bool value) {
    autoConnect.value = value;
    _storage.write('auto_connect', value);
  }

  void setProtocol(VpnProtocol value) {
    protocol.value = value;
    _storage.write('protocol', value.name);
  }

  void setFavoritesFirst(bool value) {
    favoritesFirst.value = value;
    _storage.write('favorites_first', value);
  }
}
