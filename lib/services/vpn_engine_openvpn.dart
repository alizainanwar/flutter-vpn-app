import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:openvpn_flutter/openvpn_flutter.dart';

import '../models/vpn_server.dart';
import 'vpn_engine.dart';
import 'vpn_engine_windows.dart';

/// Real tunnel on Android via the openvpn_flutter plugin (bundled
/// OpenVPN engine, no separate OpenVPN install needed).
///
/// Web never imports this file (see vpn_engine.dart). iOS needs a
/// Network Extension target before connect works there — Android
/// only for now.
class OpenVpnEngine implements VpnEngine {
  OpenVpnEngine() : _openvpn = OpenVPN();

  final OpenVPN _openvpn;

  final _stateController = StreamController<VpnConnectionState>.broadcast();
  final _trafficController = StreamController<VpnTraffic>.broadcast();

  VpnConnectionState _state = VpnConnectionState.disconnected;
  bool _listening = false;

  @override
  Stream<VpnConnectionState> get stateStream => _stateController.stream;

  @override
  Stream<VpnTraffic> get trafficStream => _trafficController.stream;

  @override
  bool get supportsConnect => true;

  /// Subscribes the plugin streams and initializes once, lazily —
  /// so building this engine makes no platform calls (e.g. in
  /// widget tests, where there is no engine to talk to).
  void _ensureListening() {
    if (_listening) return;
    _listening = true;
    _openvpn.stageStream.listen(_onStage);
    _openvpn.statusStream.listen(_onStatus);
    // The connection notification shows "<Country> VPN" (the name
    // passed to connect) with live traffic counters, refreshed by
    // the service while connected and removed on disconnect.
    _openvpn.initialize(showTrafficInNotification: true);
  }

  void _onStage(VPNStage stage) {
    final VpnConnectionState next;
    if (stage.isConnected) {
      next = VpnConnectionState.connected;
    } else if (stage.isDisconnected) {
      next = VpnConnectionState.disconnected;
    } else if (stage == VPNStage.denied ||
        stage == VPNStage.error ||
        stage == VPNStage.auth_failed) {
      next = VpnConnectionState.error;
    } else {
      next = VpnConnectionState.connecting;
    }
    if (next != _state) {
      _state = next;
      _stateController.add(next);
    }
  }

  void _onStatus(VpnStatus status) {
    _trafficController.add(
      VpnTraffic(
        downloadBps: status.speedIn ?? 0,
        uploadBps: status.speedOut ?? 0,
        connectedOn: status.connectedOn,
      ),
    );
  }

  @override
  Future<bool> connect(VpnServer server, {bool useTcp = false}) async {
    _ensureListening();
    final config = prepareConfig(
      utf8.decode(base64.decode(base64.normalize(server.configBase64))),
      useTcp: useTcp,
      fixedProtocol: server.fixedProtocol,
    );
    return _openvpn.connect(
      config,
      '${server.country} VPN',
      username: server.username,
      password: server.password,
    );
  }

  @override
  Future<void> disconnect() async {
    _ensureListening();
    await _openvpn.disconnect();
  }

  @override
  Future<void> openSystemVpnSettings() async {
    _ensureListening();
    await _openvpn.openVpnSettings();
  }

  @override
  void dispose() {
    _stateController.close();
    _trafficController.close();
    _openvpn.dispose();
  }
}

/// Picks the engine for this platform: the bundled OpenVPN binary
/// on Windows, the openvpn_flutter plugin on Android. Web never
/// reaches this file (see vpn_engine.dart).
VpnEngine createVpnEngine() =>
    Platform.isWindows ? WindowsVpnEngine() : OpenVpnEngine();
