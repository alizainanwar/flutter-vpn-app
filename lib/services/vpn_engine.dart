import '../models/vpn_server.dart';

/// Platform engine for the real VPN tunnel.
///
/// Android uses OpenVPN through [vpn_engine_openvpn.dart], Windows
/// runs the bundled OpenVPN binary through
/// [vpn_engine_windows.dart]; the web build gets a no-op stub from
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
/// VPNGate configs ship as UDP on port 1194 or TCP on port 443.
/// The setting switches both ways:
///
/// * TCP: proto becomes `tcp`, remote port 1194 becomes 443.
/// * UDP (default): proto becomes `udp`, remote port becomes 1194.
///
/// The UDP direction matters: a TCP config stays TCP even when the
/// user picks UDP unless it is rewritten, and OpenVPN over TCP is
/// far slower than over UDP — TCP inside TCP retransmits twice on
/// every lost packet (the classic TCP-over-TCP meltdown), so a
/// "connected" tunnel can crawl at ~1 KB/s. UDP is tried first;
/// the connect retry chain falls back to TCP on its own if UDP is
/// blocked on the network.
String applyProtocol(String config, {required bool useTcp}) {
  var out = config;
  if (useTcp) {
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
  if (RegExp(r'^proto\s', multiLine: true).hasMatch(out)) {
    out = out.replaceAllMapped(
      RegExp(r'^proto\s+\S+.*$', multiLine: true),
      (_) => 'proto udp',
    );
  } else {
    out = '$out\nproto udp';
  }
  // VPNGate listens for UDP on 1194 whatever TCP port the config
  // used. A remote line without a port keeps OpenVPN's default
  // (1194), so only lines with a port are rewritten.
  out = out.replaceAllMapped(
    RegExp(r'^(remote\s+\S+)\s+\d+\s*$', multiLine: true),
    (m) => '${m[1]} 1194',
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
///
/// Also append `block-ipv6`: the tunnel is IPv4-only, and on
/// Android an IPv6-capable network lets IPv6 traffic bypass the
/// tunnel entirely — the phone asks the ISP (not the VPN) for the
/// blocked site, so it stays blocked while the app says
/// "Connected". Blocking IPv6 forces the browser onto IPv4 through
/// the tunnel. The bundled engine is OpenVPN 2.7, which supports
/// this option (verified in the native library).
///
/// [fixedProtocol] configs keep their own proto/port (the second
/// server source only listens on its published ports); routing,
/// DNS and IPv6 handling still apply.
String prepareConfig(
  String config, {
  required bool useTcp,
  bool fixedProtocol = false,
}) {
  var out = fixedProtocol
      ? config
      : applyProtocol(config, useTcp: useTcp);
  // A bare `redirect-gateway` relies on the server pushing a new
  // default route; on Android that left traffic outside the tunnel
  // ("Connected" but the public IP still Pakistan — List 2, seen
  // 15 Dec). def1 adds the two /1 routes the plugin applies
  // reliably, so upgrade the bare form instead of keeping it.
  out = out.replaceAllMapped(
    RegExp(r'^redirect-gateway[ \t]*$', multiLine: true),
    (_) => 'redirect-gateway def1',
  );
  if (!RegExp(r'^redirect-gateway\b', multiLine: true).hasMatch(out)) {
    out = '$out\nredirect-gateway def1';
  }
  // Older configs pin a CBC cipher with no data-ciphers line
  // (List 3). OpenVPN 2.7 refuses CBC-only negotiation unless a
  // fallback is declared, so the connect never completes. Declare
  // GCM first, CBC as fallback — the server picks what it speaks.
  if (RegExp(r'^cipher\s+\S*-CBC\b', multiLine: true).hasMatch(out) &&
      !RegExp(r'^data-ciphers\b', multiLine: true).hasMatch(out)) {
    out = '$out\ndata-ciphers AES-256-GCM:AES-128-GCM:AES-256-CBC'
        '\ndata-ciphers-fallback AES-256-CBC';
  }
  if (!RegExp(r'^dhcp-option\s+DNS\b', multiLine: true).hasMatch(out)) {
    out = '$out\ndhcp-option DNS 1.1.1.1\ndhcp-option DNS 8.8.8.8';
  }
  if (!RegExp(r'^block-ipv6\b', multiLine: true).hasMatch(out)) {
    out = '$out\nblock-ipv6';
  }
  return out;
}
