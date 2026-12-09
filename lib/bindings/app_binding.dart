import 'package:get/get.dart';

import '../controllers/nav_controller.dart';
import '../controllers/server_controller.dart';

class AppBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ServerController>(() => ServerController());
    Get.lazyPut<NavController>(() => NavController());
  }
}
