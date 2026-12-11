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

  /// When > 0, connect throws this many times before succeeding —
  /// simulates a bad server config.
  var throwOnConnectCount = 0;

  /// When > 0, connect never completes this many times — simulates
  /// a hung native start (e.g. a VPN permission result that never
  /// arrives, leaving the app stuck on "Connecting...").
  var hangOnConnectCount = 0;

  @override
  Stream<VpnConnectionState> get stateStream => stateController.stream;

  @override
  Stream<VpnTraffic> get trafficStream => trafficController.stream;

  @override
  bool get supportsConnect => true;

  @override
  Future<bool> connect(VpnServer server, {bool useTcp = false}) async {
    if (hangOnConnectCount > 0) {
      hangOnConnectCount--;
      return Completer<bool>().future;
    }
    if (throwOnConnectCount > 0) {
      throwOnConnectCount--;
      throw Exception('bad config');
    }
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
