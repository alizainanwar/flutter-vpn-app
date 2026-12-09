import 'dart:async';

import 'package:get/get.dart';

import '../models/vpn_server.dart';
import '../services/vpn_engine.dart';
import 'server_controller.dart';
import 'settings_controller.dart';

/// Owns the VPN connection: stage, live speeds, connected time.
/// The power button talks to this, never to the engine directly.
class ConnectionController extends GetxController {
  ConnectionController({
    VpnEngine? engine,
    ServerController? servers,
    SettingsController? settings,
  }) : _engine = engine ?? createVpnEngine(),
       _servers = servers,
       _settings = settings;

  final VpnEngine _engine;
  final ServerController? _servers;
  final SettingsController? _settings;

  final state = VpnConnectionState.disconnected.obs;
  final errorMessage = ''.obs;
  final downloadBps = 0.obs;
  final uploadBps = 0.obs;

  /// Seconds since the tunnel came up.
  final connectedSeconds = 0.obs;

  /// Server the tunnel is up on (or connecting to). Null while idle.
  final connectedServer = Rxn<VpnServer>();

  StreamSubscription<VpnConnectionState>? _stateSub;
  StreamSubscription<VpnTraffic>? _trafficSub;
  Timer? _timer;
  bool _autoConnectTried = false;
  bool _initialized = false;

  bool get isConnected => state.value == VpnConnectionState.connected;
  bool get isConnecting => state.value == VpnConnectionState.connecting;

  String get durationText => formatDuration(connectedSeconds.value);
  String get downloadText => formatSpeed(downloadBps.value);
  String get uploadText => formatSpeed(uploadBps.value);

  @override
  void onInit() {
    // Get.put already calls onInit; the tests call it again by hand,
    // so guard against subscribing twice.
    if (_initialized) return;
    _initialized = true;
    super.onInit();
    _stateSub = _engine.stateStream.listen(_onState);
    _trafficSub = _engine.trafficStream.listen(_onTraffic);
    final servers = _servers;
    if (servers != null) {
      ever(servers.servers, (_) => _maybeAutoConnect());
      _maybeAutoConnect();
    }
  }

  @override
  void onClose() {
    _stateSub?.cancel();
    _trafficSub?.cancel();
    _timer?.cancel();
    _engine.dispose();
    super.onClose();
  }

  Future<void> toggleConnection() async {
    if (isConnected || isConnecting) {
      await disconnect();
    } else {
      await connect();
    }
  }

  Future<void> connect([VpnServer? server]) async {
    final target = server ?? _servers?.currentServer;
    if (target == null) {
      errorMessage.value = 'No server picked yet.';
      return;
    }
    if (!_engine.supportsConnect) {
      errorMessage.value =
          'Connect works in the Android app — the web version is a preview only.';
      state.value = VpnConnectionState.error;
      return;
    }
    errorMessage.value = '';
    connectedServer.value = target;
    state.value = VpnConnectionState.connecting;
    final useTcp = _settings?.protocol.value == VpnProtocol.tcp;
    final started = await _engine.connect(target, useTcp: useTcp);
    if (!started) {
      state.value = VpnConnectionState.error;
      errorMessage.value = 'VPN permission was refused.';
    }
  }

  Future<void> disconnect() async {
    await _engine.disconnect();
  }

  Future<void> openSystemVpnSettings() => _engine.openSystemVpnSettings();

  void _onState(VpnConnectionState next) {
    state.value = next;
    if (next == VpnConnectionState.connected) {
      errorMessage.value = '';
      _startTimer();
    } else {
      _stopTimer();
      if (next == VpnConnectionState.disconnected) {
        connectedServer.value = null;
        downloadBps.value = 0;
        uploadBps.value = 0;
      }
      if (next == VpnConnectionState.error && errorMessage.value.isEmpty) {
        errorMessage.value = 'Could not connect. Try another server.';
      }
    }
  }

  void _onTraffic(VpnTraffic traffic) {
    downloadBps.value = traffic.downloadBps;
    uploadBps.value = traffic.uploadBps;
  }

  void _startTimer() {
    _timer?.cancel();
    connectedSeconds.value = 0;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      connectedSeconds.value++;
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
    connectedSeconds.value = 0;
  }

  void _maybeAutoConnect() {
    if (_autoConnectTried) return;
    if (_settings?.autoConnect.value != true) return;
    final servers = _servers;
    if (servers == null || servers.servers.isEmpty) return;
    if (state.value != VpnConnectionState.disconnected) return;
    _autoConnectTried = true;
    unawaited(connect());
  }
}

/// 3661 -> '01:01:01'.
String formatDuration(int totalSeconds) {
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(hours)}:${two(minutes)}:${two(seconds)}';
}

/// Bytes per second -> '1.23 MBp/s' (matches the Home screen units).
String formatSpeed(int bytesPerSecond) {
  if (bytesPerSecond >= 1000000) {
    return '${(bytesPerSecond / 1000000).toStringAsFixed(2)} MBp/s';
  }
  if (bytesPerSecond >= 1000) {
    return '${(bytesPerSecond / 1000).toStringAsFixed(2)} KBp/s';
  }
  return '$bytesPerSecond Bp/s';
}
