import 'package:get/get.dart';

import '../controllers/connection_controller.dart';
import '../controllers/language_controller.dart';
import '../controllers/nav_controller.dart';
import '../controllers/server_controller.dart';
import '../controllers/settings_controller.dart';
import '../services/voice_search.dart';
import '../services/vpn_engine.dart';

class AppBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<LanguageController>(() => LanguageController());
    Get.lazyPut<SettingsController>(() => SettingsController());
    Get.lazyPut<ServerController>(
      () => ServerController(settings: Get.find<SettingsController>()),
    );
    Get.lazyPut<ConnectionController>(
      () => ConnectionController(
        engine: createVpnEngine(),
        servers: Get.find<ServerController>(),
        settings: Get.find<SettingsController>(),
      ),
    );
    Get.lazyPut<NavController>(() => NavController());
    Get.lazyPut<VoiceSearchService>(() => VoiceSearchService());
  }
}
