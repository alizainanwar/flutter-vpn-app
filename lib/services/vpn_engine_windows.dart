import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../models/vpn_server.dart';
import 'vpn_engine.dart';

/// Real tunnel on Windows: runs the bundled OpenVPN binary as a
/// child process (the openvpn_flutter plugin does not run on
/// Windows).
///
/// The app installer bundles OpenVPN (openvpn.exe + wintun.dll) in
/// an `openvpn` folder next to the app exe, so the user installs
/// nothing separately. The first connect needs admin rights once,
/// so OpenVPN can install the wintun driver — the same as any real
/// VPN app. After that it just works.
///
/// At runtime the engine writes the picked server's .ovpn config
/// to a temp file, starts `openvpn --config <file>`, watches its
/// output for "Initialization Sequence Completed" (connected) or a
/// fatal error, and kills the process to disconnect.
class WindowsVpnEngine implements VpnEngine {
  /// [openVpnExe] pins the binary (used by tests). [exeDir] and
  /// [tempDir] pin the folders the engine searches and writes in.
  WindowsVpnEngine({String? openVpnExe, String? exeDir, String? tempDir})
      : _openVpnExeOverride = openVpnExe,
        _exeDirOverride = exeDir,
        _tempDirOverride = tempDir;

  final String? _openVpnExeOverride;
  final String? _exeDirOverride;
  final String? _tempDirOverride;

  final _stateController = StreamController<VpnConnectionState>.broadcast();
  final _trafficController = StreamController<VpnTraffic>.broadcast();

  VpnConnectionState _state = VpnConnectionState.disconnected;
  Process? _process;
  File? _configFile;
  File? _authFile;
  StreamSubscription<String>? _stdoutSub;
  StreamSubscription<String>? _stderrSub;

  @override
  Stream<VpnConnectionState> get stateStream => _stateController.stream;

  @override
  Stream<VpnTraffic> get trafficStream => _trafficController.stream;

  @override
  bool get supportsConnect => true;

  @override
  Future<bool> connect(VpnServer server, {bool useTcp = false}) async {
    if (_process != null) await disconnect();
    final exe = _openVpnExeOverride ??
        resolveOpenVpnExe(
          exeDir: _exeDirOverride ?? _appDir,
          pathEnv: Platform.environment['PATH'],
        );
    if (exe == null) {
      _setState(VpnConnectionState.error);
      return false;
    }
    var config = prepareConfig(
      utf8.decode(base64.decode(base64.normalize(server.configBase64))),
      useTcp: useTcp,
      fixedProtocol: server.fixedProtocol,
    );
    final dir = Directory(
      '${_tempDirOverride ?? Directory.systemTemp.path}'
      '${Platform.pathSeparator}vpn_app',
    );
    await dir.create(recursive: true);
    // Configs with `auth-user-pass` need the login in a file —
    // without one OpenVPN waits for console input that never comes.
    if (server.username != null && server.password != null) {
      _authFile = File(
        '${dir.path}${Platform.pathSeparator}auth.txt',
      );
      await _authFile!.writeAsString(
        '${server.username}\n${server.password}\n',
      );
      config = config.replaceAllMapped(
        RegExp(r'^auth-user-pass\s*$', multiLine: true),
        (_) => 'auth-user-pass ${_authFile!.path}',
      );
    }
    _configFile = File(
      '${dir.path}${Platform.pathSeparator}${configFileName(server.hostname)}',
    );
    await _configFile!.writeAsString(config);
    Process process;
    try {
      process = await Process.start(exe, [
        '--config',
        _configFile!.path,
      ]);
    } catch (_) {
      await _cleanupConfig();
      _setState(VpnConnectionState.error);
      return false;
    }
    _process = process;
    _setState(VpnConnectionState.connecting);
    _stdoutSub = process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(_onLogLine);
    _stderrSub = process.stderr
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(_onLogLine);
    unawaited(process.exitCode.then((_) {
      // The tunnel died on its own (or was killed): back to idle.
      if (_process == process) {
        _process = null;
        _setState(VpnConnectionState.disconnected);
        unawaited(_cleanupConfig());
      }
    }));
    return true;
  }

  @override
  Future<void> disconnect() async {
    final process = _process;
    _process = null;
    await _stdoutSub?.cancel();
    await _stderrSub?.cancel();
    _stdoutSub = null;
    _stderrSub = null;
    process?.kill();
    await _cleanupConfig();
    _setState(VpnConnectionState.disconnected);
  }

  @override
  Future<void> openSystemVpnSettings() async {
    try {
      await Process.start('cmd', [
        '/c',
        'start',
        '',
        'ms-settings:network-vpn',
      ]);
    } catch (_) {
      // No VPN settings page to open: ignore.
    }
  }

  @override
  void dispose() {
    unawaited(disconnect());
    _stateController.close();
    _trafficController.close();
  }

  void _onLogLine(String line) {
    final next = stateFromLogLine(line);
    if (next == null || next == _state) return;
    _setState(next);
    if (next == VpnConnectionState.connected &&
        !_trafficController.isClosed) {
      _trafficController.add(
        VpnTraffic(
          downloadBps: 0,
          uploadBps: 0,
          connectedOn: DateTime.now(),
        ),
      );
    }
  }

  void _setState(VpnConnectionState next) {
    if (next == _state || _stateController.isClosed) return;
    _state = next;
    _stateController.add(next);
  }

  Future<void> _cleanupConfig() async {
    final file = _configFile;
    _configFile = null;
    try {
      await file?.delete();
    } catch (_) {
      // Temp file already gone: ignore.
    }
    final auth = _authFile;
    _authFile = null;
    try {
      await auth?.delete();
    } catch (_) {
      // Temp file already gone: ignore.
    }
  }

  /// Folder the app exe lives in — where the bundled `openvpn`
  /// folder sits next to it.
  String get _appDir =>
      File(Platform.resolvedExecutable).parent.path;

  /// Maps one OpenVPN log line to a connection state, or null
  /// when the line says nothing about the tunnel.
  static VpnConnectionState? stateFromLogLine(String line) {
    if (line.contains('Initialization Sequence Completed')) {
      return VpnConnectionState.connected;
    }
    if (line.contains('AUTH_FAILED') ||
        line.contains('TLS Error') ||
        line.contains('Exiting due to fatal error') ||
        line.contains('Cannot resolve host address') ||
        line.contains('Connection refused')) {
      return VpnConnectionState.error;
    }
    return null;
  }

  /// Safe temp-file name for a server's .ovpn config.
  static String configFileName(String hostname) {
    final safe = hostname.replaceAll(RegExp(r'[^A-Za-z0-9_.-]'), '_');
    return '$safe.ovpn';
  }

  /// Finds the OpenVPN binary: the bundled copy next to the app
  /// exe first (`openvpn/bin/openvpn.exe`, then
  /// `openvpn/openvpn.exe`), then `openvpn.exe` on PATH. Null when
  /// there is no OpenVPN on this machine.
  static String? resolveOpenVpnExe({
    required String exeDir,
    String? pathEnv,
  }) {
    final sep = Platform.pathSeparator;
    for (final candidate in [
      '$exeDir${sep}openvpn${sep}bin${sep}openvpn.exe',
      '$exeDir${sep}openvpn${sep}openvpn.exe',
    ]) {
      if (File(candidate).existsSync()) return candidate;
    }
    final path = pathEnv ?? '';
    for (final dir in path.split(Platform.isWindows ? ';' : ':')) {
      if (dir.isEmpty) continue;
      final candidate = '$dir${sep}openvpn.exe';
      if (File(candidate).existsSync()) return candidate;
    }
    return null;
  }
}
