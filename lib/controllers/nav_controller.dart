import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'server_controller.dart';

/// Bottom-nav and server-screen tab state for the app shell.
enum ServerTab { countries, devices, specialty }

class NavController extends GetxController {
  /// Key for the app shell Scaffold, so the drawer can be opened
  /// from the Home screen menu button.
  final scaffoldKey = GlobalKey<ScaffoldState>();

  void openDrawer() => scaffoldKey.currentState?.openDrawer();

  /// 0 = Home, 1 = Servers, 2 = Favorites (server list, favorites only).
  final currentTab = 0.obs;

  /// Active tab on the server screen.
  final serverTab = ServerTab.countries.obs;

  void goHome() => currentTab.value = 0;

  void goServers() {
    Get.find<ServerController>().showFavoritesOnly.value = false;
    // Always land on the main list — a stale Devices/Specialty tab
    // from the last visit would otherwise greet the user instead.
    serverTab.value = ServerTab.countries;
    currentTab.value = 1;
  }

  void goFavorites() {
    Get.find<ServerController>().showFavoritesOnly.value = true;
    serverTab.value = ServerTab.countries;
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
