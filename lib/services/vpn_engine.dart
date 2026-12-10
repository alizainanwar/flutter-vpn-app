import '../models/vpn_server.dart';

/// Platform engine for the real VPN tunnel.
///
/// Android (and iOS/macOS later) use OpenVPN through
/// [vpn_engine_openvpn.dart]; the web build gets a no-op stub from
/// [vpn_engine_stub.dart], so the web build still compiles.
export 'vpn_engine_openvpn.dart'
    if (dart.library.js_interop) 'vpn_engine_stub.dart';

/// Connection state shown in the UI.
enum VpnConnectionState { disconnected, connecting, connected, error }

/// Live traffic for a connected tunnel.
class VpnTraffic {
  const VpnTraffic({
    required this.downloadBps,
    required this.uploadBps,
    this.connectedOn,
  });

  /// Bytes per second coming down.
  final int downloadBps;

  /// Bytes per second going up.
  final int uploadBps;

  /// When the tunnel came up, null while not connected.
  final DateTime? connectedOn;
}

/// The real tunnel, behind a platform wall. The web stub never
/// connects: [supportsConnect] is false there.
abstract class VpnEngine {
  Stream<VpnConnectionState> get stateStream;
  Stream<VpnTraffic> get trafficStream;

  /// Whether this platform can open a tunnel at all.
  bool get supportsConnect;

  /// Connect to [server]. Returns false when the platform refuses
  /// (e.g. the user denied the VPN permission).
  Future<bool> connect(VpnServer server, {bool useTcp = false});

  Future<void> disconnect();

  /// Opens the system VPN settings (Android: where "Block connections
  /// without VPN" lives). No-op where the platform has none.
  Future<void> openSystemVpnSettings();

  void dispose();
}

/// Applies the protocol setting to a decoded .ovpn config.
///
/// VPNGate configs ship as UDP on port 1194. For TCP, switch the
/// proto line and the remote port (VPNGate listens for TCP on 443).
/// UDP configs pass through untouched.
String applyProtocol(String config, {required bool useTcp}) {
  if (!useTcp) return config;
  var out = config;
  if (RegExp(r'^proto\s', multiLine: true).hasMatch(out)) {
    out = out.replaceAllMapped(
      RegExp(r'^proto\s+\S+.*$', multiLine: true),
      (_) => 'proto tcp',
    );
  } else {
    out = '$out\nproto tcp';
  }
  out = out.replaceAllMapped(
    RegExp(r'^(remote\s+\S+)\s+1194\s*$', multiLine: true),
    (m) => '${m[1]} 443',
  );
  return out;
}

/// Prepares a decoded .ovpn config for connecting: protocol first,
/// then routing.
///
/// VPNGate configs ship without `redirect-gateway` and without a
/// `dhcp-option DNS`. The tunnel still comes up ("Connected"), but
/// no traffic is routed through it — and DNS keeps going to the
/// local ISP, which answers blocked domains as blocked. So append
/// both when the config lacks them: all traffic through the tunnel,
/// DNS to public resolvers instead of the ISP.
String prepareConfig(String config, {required bool useTcp}) {
  var out = applyProtocol(config, useTcp: useTcp);
  if (!RegExp(r'^redirect-gateway\b', multiLine: true).hasMatch(out)) {
    out = '$out\nredirect-gateway def1';
  }
  if (!RegExp(r'^dhcp-option\s+DNS\b', multiLine: true).hasMatch(out)) {
    out = '$out\ndhcp-option DNS 1.1.1.1\ndhcp-option DNS 8.8.8.8';
  }
  return out;
}
