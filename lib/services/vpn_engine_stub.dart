import '../models/vpn_server.dart';
import 'vpn_engine.dart';

/// No-op engine for the web build: the web version is a preview
/// only and never opens a tunnel.
class StubVpnEngine implements VpnEngine {
  @override
  Stream<VpnConnectionState> get stateStream =>
      const Stream<VpnConnectionState>.empty();

  @override
  Stream<VpnTraffic> get trafficStream => const Stream<VpnTraffic>.empty();

  @override
  bool get supportsConnect => false;

  @override
  Future<bool> connect(VpnServer server, {bool useTcp = false}) async =>
      false;

  @override
  Future<void> disconnect() async {}

  @override
  Future<void> openSystemVpnSettings() async {}

  @override
  void dispose() {}
}

VpnEngine createVpnEngine() => StubVpnEngine();
