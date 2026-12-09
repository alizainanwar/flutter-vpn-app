import 'package:get/get.dart';

import 'server_controller.dart';

/// Bottom-nav and server-screen tab state for the app shell.
enum ServerTab { countries, devices, specialty }

class NavController extends GetxController {
  /// 0 = Home, 1 = Servers, 2 = Favorites (server list, favorites only).
  final currentTab = 0.obs;

  /// Active tab on the server screen.
  final serverTab = ServerTab.countries.obs;

  void goHome() => currentTab.value = 0;

  void goServers() {
    Get.find<ServerController>().showFavoritesOnly.value = false;
    currentTab.value = 1;
  }

  void goFavorites() {
    Get.find<ServerController>().showFavoritesOnly.value = true;
    currentTab.value = 2;
  }

  void goTab(int index) {
    switch (index) {
      case 0:
        goHome();
      case 1:
        goServers();
      case 2:
        goFavorites();
    }
  }

  void setServerTab(ServerTab tab) => serverTab.value = tab;
}
