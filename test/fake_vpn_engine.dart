import 'dart:async';

import 'package:vpn_app/models/vpn_server.dart';
import 'package:vpn_app/services/vpn_engine.dart';

/// Fake engine for widget/controller tests: the test drives the
/// state and traffic streams by hand.
class FakeVpnEngine implements VpnEngine {
  final stateController = StreamController<VpnConnectionState>.broadcast();
  final trafficController = StreamController<VpnTraffic>.broadcast();

  VpnServer? lastConnectedServer;
  bool? lastUseTcp;
  var connectResult = true;
  var disconnectCalled = false;
  var systemSettingsOpened = false;

  @override
  Stream<VpnConnectionState> get stateStream => stateController.stream;

  @override
  Stream<VpnTraffic> get trafficStream => trafficController.stream;

  @override
  bool get supportsConnect => true;

  @override
  Future<bool> connect(VpnServer server, {bool useTcp = false}) async {
    lastConnectedServer = server;
    lastUseTcp = useTcp;
    return connectResult;
  }

  @override
  Future<void> disconnect() async {
    disconnectCalled = true;
  }

  @override
  Future<void> openSystemVpnSettings() async {
    systemSettingsOpened = true;
  }

  @override
  void dispose() {
    stateController.close();
    trafficController.close();
  }

  void emitState(VpnConnectionState state) => stateController.add(state);

  void emitTraffic({required int downloadBps, required int uploadBps}) {
    trafficController.add(
      VpnTraffic(downloadBps: downloadBps, uploadBps: uploadBps),
    );
  }
}
