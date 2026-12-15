import 'dart:async';

import 'package:get/get.dart';

import '../models/vpn_server.dart';
import '../services/ip_check_service.dart';
import '../services/notification_permission.dart';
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
    IpCheckService? ipCheck,
    Future<void> Function()? requestNotificationPermission,
    this.connectStartTimeout = const Duration(seconds: 15),
    this.ipCheckSettle = const Duration(seconds: 3),
    this.ipCheckRetry = const Duration(seconds: 5),
  }) : _engine = engine ?? createVpnEngine(),
       _servers = servers,
       _settings = settings,
       _ipCheck = ipCheck ?? IpCheckService(),
       _requestNotificationPermission =
           requestNotificationPermission ??
           NotificationPermission.requestIfNeeded;

  final VpnEngine _engine;
  final ServerController? _servers;
  final SettingsController? _settings;
  final IpCheckService _ipCheck;

  /// Android 13+ shade notification permission, asked on connect.
  /// Denied is fine — the VPN works without the notification.
  final Future<void> Function() _requestNotificationPermission;

  /// How long one connect attempt may take to *start* (the native
  /// side answering). The native start can hang forever — e.g. a
  /// VPN permission result that never arrives — so without this
  /// bound the app sticks on "Connecting..." and the 25-second
  /// attempt timeout never arms, because it only arms after the
  /// start returns.
  final Duration connectStartTimeout;

  /// Wait before the first public-IP check after connecting, and
  /// between rechecks while it still reads Pakistan.
  final Duration ipCheckSettle;
  final Duration ipCheckRetry;

  final state = VpnConnectionState.disconnected.obs;
  final errorMessage = ''.obs;
  final downloadBps = 0.obs;
  final uploadBps = 0.obs;

  /// What the internet sees as this device's address while the
  /// tunnel is up. Null while disconnected or while the check is
  /// still running. If the country here is still Pakistan, the
  /// traffic is leaking past the tunnel.
  final publicIp = Rxn<PublicIpInfo>();

  /// True when the last IP check failed (both lookup services
  /// unreachable) — the Home screen shows a retry instead of
  /// spinning on "Checking IP…" forever.
  final publicIpFailed = false.obs;

  /// Seconds since the tunnel came up.
  final connectedSeconds = 0.obs;

  /// Server the tunnel is up on (or connecting to). Null while idle.
  final connectedServer = Rxn<VpnServer>();

  /// Auto mode (the Auto button on Home): keep moving to the next
  /// server until one connects — through the whole list, then
  /// reload the list and go again. Only the user stops it (Auto
  /// button again, or the power button), or a refused VPN
  /// permission, which no retry can fix.
  final autoMode = false.obs;

  /// How many servers Auto has tried in this run.
  final autoAttempts = 0.obs;
  var _autoGeneration = 0;

  StreamSubscription<VpnConnectionState>? _stateSub;
  StreamSubscription<VpnTraffic>? _trafficSub;
  Timer? _timer;
  bool _autoConnectTried = false;
  bool _initialized = false;

  /// One connect attempt: a server, over UDP or TCP.
  ///
  /// A single server can hang forever on "connecting" — a dead
  /// volunteer server never answers, and the OpenVPN engine keeps
  /// retrying it. So connect runs a short list of attempts instead
  /// of one endless one: the picked server, then the next server,
  /// then both again over TCP (port 443, which most networks let
  /// through even when UDP 1194 is blocked).
  static const _connectTimeout = Duration(seconds: 25);

  List<_ConnectAttempt> _attempts = const [];
  var _attemptIndex = 0;
  Timer? _connectTimer;

  /// True while a new attempt is being started: stale state events
  /// from the abandoned attempt must not clobber the new one.
  var _switching = false;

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
    _connectTimer?.cancel();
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
    // A manual connect ends any Auto run.
    autoMode.value = false;
    _autoGeneration++;
    final target = server ?? _servers?.currentServer;
    if (target == null) {
      errorMessage.value = 'No server picked yet.';
      return;
    }
    // Shade notification permission (Android 13+), asked once per
    // run and never blocking the connect.
    unawaited(
      _requestNotificationPermission().catchError((_) {}),
    );
    if (!_engine.supportsConnect) {
      errorMessage.value =
          'Connect works in the Android app — the web version is a preview only.';
      state.value = VpnConnectionState.error;
      return;
    }
    // Switching server while a tunnel is up: bring the old tunnel
    // down first, then start the new one. Starting a second
    // session on top of a live one leaves the app stuck on
    // "Connecting..." on some phones.
    if (isConnected || isConnecting) {
      await disconnect();
    }
    _attempts = _buildAttempts(target);
    _attemptIndex = 0;
    await _tryAttempt();
  }

  /// The Auto button: start the keep-trying run, or stop it.
  Future<void> toggleAuto() async {
    if (autoMode.value) {
      await disconnect();
      return;
    }
    if (!_engine.supportsConnect) {
      errorMessage.value =
          'Connect works in the Android app — the web version is a preview only.';
      state.value = VpnConnectionState.error;
      return;
    }
    unawaited(
      _requestNotificationPermission().catchError((_) {}),
    );
    if (isConnected || isConnecting) {
      await disconnect();
    }
    autoMode.value = true;
    autoAttempts.value = 0;
    final generation = ++_autoGeneration;
    _attempts = _buildAutoAttempts();
    _attemptIndex = 0;
    if (_attempts.isEmpty) {
      // No servers loaded yet: load, then start.
      await _servers?.loadServers();
      if (!autoMode.value || generation != _autoGeneration) return;
      _attempts = _buildAutoAttempts();
      _attemptIndex = 0;
    }
    await _tryAttempt();
  }

  /// Every visible server on the preferred protocol, then every
  /// server again on the other protocol. Fixed-protocol servers
  /// ignore the flag in prepareConfig, so they simply repeat.
  List<_ConnectAttempt> _buildAutoAttempts() {
    final visible = _servers?.visibleServers ?? const <VpnServer>[];
    final preferTcp = _settings?.protocol.value == VpnProtocol.tcp;
    return [
      for (final s in visible) _ConnectAttempt(s, preferTcp),
      for (final s in visible) _ConnectAttempt(s, !preferTcp),
    ];
  }

  /// The picked server first, then the next server, then both again
  /// on the other protocol. The protocol the user picked in settings
  /// goes first; the other one is the fallback.
  List<_ConnectAttempt> _buildAttempts(VpnServer first) {
    final visible = _servers?.visibleServers ?? <VpnServer>[first];
    final others = visible
        .where((s) => s.hostname != first.hostname)
        .take(1)
        .toList();
    final preferTcp = _settings?.protocol.value == VpnProtocol.tcp;
    return [
      _ConnectAttempt(first, preferTcp),
      if (others.isNotEmpty) _ConnectAttempt(others.first, preferTcp),
      _ConnectAttempt(first, !preferTcp),
      if (others.isNotEmpty) _ConnectAttempt(others.first, !preferTcp),
    ];
  }

  Future<void> _tryAttempt() async {
    // A disconnect landed first (e.g. the user tapped power while an
    // attempt was starting): stay disconnected, do not touch state.
    if (_attempts.isEmpty) return;
    if (_attemptIndex >= _attempts.length) {
      if (autoMode.value) {
        // Whole list tried, none connected: reload fresh servers
        // and go again — Auto does not stop on its own.
        final generation = _autoGeneration;
        await _servers?.loadServers();
        if (!autoMode.value || generation != _autoGeneration) return;
        _attempts = _buildAutoAttempts();
        _attemptIndex = 0;
        if (_attempts.isEmpty) {
          // Still nothing (offline?): wait, then retry the load.
          await Future<void>.delayed(const Duration(seconds: 10));
          if (!autoMode.value || generation != _autoGeneration) return;
          unawaited(_tryAttempt());
          return;
        }
        unawaited(_tryAttempt());
        return;
      }
      _connectTimer?.cancel();
      state.value = VpnConnectionState.error;
      errorMessage.value =
          'Could not connect. Check your internet and try another server.';
      return;
    }
    final attempt = _attempts[_attemptIndex];
    _attemptIndex++;
    if (autoMode.value) autoAttempts.value++;
    errorMessage.value = '';
    connectedServer.value = attempt.server;
    state.value = VpnConnectionState.connecting;
    _switching = true;
    var started = false;
    var failedToStart = false;
    try {
      // Bounded: a native start that never answers must not hang
      // the whole retry chain — a timeout counts as a failed
      // start and the next server is tried.
      started = await _engine
          .connect(attempt.server, useTcp: attempt.useTcp)
          .timeout(connectStartTimeout);
    } catch (_) {
      // A bad config or a failed start: this server is unusable,
      // move on to the next attempt instead of hanging on "connecting".
      failedToStart = true;
    }
    _switching = false;
    if (_attempts.isEmpty) {
      // The user disconnected while this attempt was starting: stop
      // the engine we just started and stay disconnected.
      unawaited(_engine.disconnect());
      return;
    }
    if (failedToStart) {
      unawaited(_tryAttempt());
      return;
    }
    if (!started) {
      // The VPN permission was refused: retrying would just show the
      // system dialog again, so stop with the error. Auto stops too.
      autoMode.value = false;
      _autoGeneration++;
      _connectTimer?.cancel();
      state.value = VpnConnectionState.error;
      errorMessage.value = 'VPN permission was refused.';
      return;
    }
    _armConnectTimeout();
  }

  void _armConnectTimeout() {
    _connectTimer?.cancel();
    // Auto moves on sooner: it has the whole list to get through.
    final timeout = autoMode.value
        ? const Duration(seconds: 15)
        : _connectTimeout;
    _connectTimer = Timer(timeout, () {
      if (state.value != VpnConnectionState.connecting) return;
      // The server never answered — try the next attempt. The engine
      // replaces the running session when the next connect starts.
      unawaited(_tryAttempt());
    });
  }

  Future<void> disconnect() async {
    autoMode.value = false;
    _autoGeneration++;
    _connectTimer?.cancel();
    _switching = false;
    _attempts = const [];
    _attemptIndex = 0;
    state.value = VpnConnectionState.disconnected;
    connectedServer.value = null;
    publicIp.value = null;
    publicIpFailed.value = false;
    downloadBps.value = 0;
    uploadBps.value = 0;
    _stopTimer();
    await _engine.disconnect();
  }

  /// Re-checks the public IP (the Home screen refresh button).
  /// Only meaningful while connected.
  Future<void> refreshPublicIp() async {
    if (!isConnected) return;
    await _fetchPublicIp();
  }

  Future<void> _fetchPublicIp() async {
    publicIpFailed.value = false;
    final server = connectedServer.value;
    // Routes take a moment to settle after "Connected"; checking
    // instantly can read the pre-tunnel address and cry leak.
    // And if it still reads Pakistan, recheck a couple of times
    // before settling on the warning (seen 15 Dec: Germany server,
    // IP line still PK at 6 seconds).
    for (var attempt = 0; attempt < 3; attempt++) {
      final wait = attempt == 0 ? ipCheckSettle : ipCheckRetry;
      if (wait > Duration.zero) {
        await Future<void>.delayed(wait);
      }
      if (!isConnected || connectedServer.value != server) return;
      final info = await _ipCheck.checkIp();
      if (!isConnected || connectedServer.value != server) return;
      publicIp.value = info;
      publicIpFailed.value = info == null;
      if (info != null && info.countryCode != 'PK') return;
    }
  }

  Future<void> openSystemVpnSettings() => _engine.openSystemVpnSettings();

  void _onState(VpnConnectionState next) {
    // Events arriving while a new attempt is being started belong to
    // the abandoned attempt; ignore them so they cannot flip the
    // state back while the new attempt is running.
    if (_switching) return;
    if (next != VpnConnectionState.connecting) _connectTimer?.cancel();
    state.value = next;
    if (next == VpnConnectionState.connected) {
      // Auto got there — its job is done.
      autoMode.value = false;
      _autoGeneration++;
      errorMessage.value = '';
      _startTimer();
      unawaited(_fetchPublicIp());
    } else {
      _stopTimer();
      if (next == VpnConnectionState.disconnected) {
        connectedServer.value = null;
        publicIp.value = null;
        publicIpFailed.value = false;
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

/// One server to try, over UDP (default) or TCP.
class _ConnectAttempt {
  const _ConnectAttempt(this.server, this.useTcp);

  final VpnServer server;
  final bool useTcp;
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
