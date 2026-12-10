import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vpn_app/models/vpn_server.dart';
import 'package:vpn_app/services/vpn_engine.dart';
import 'package:vpn_app/services/vpn_engine_windows.dart';

VpnServer _server() => VpnServer(
      hostname: 'vpn123456.opengw.net',
      ip: '203.0.113.10',
      score: 100,
      ping: 20,
      speedBps: 100000000,
      country: 'Japan',
      countryCode: 'JP',
      sessions: 5,
      uptimeMs: 86400000,
      configBase64: base64.encode(utf8.encode(
        'client\ndev tun\nproto udp\nremote 203.0.113.10 1194\n',
      )),
    );

void main() {
  group('stateFromLogLine', () {
    test('completed sequence means connected', () {
      expect(
        WindowsVpnEngine.stateFromLogLine(
          'Wed Dec 10 07:00:00 2026 Initialization Sequence Completed',
        ),
        VpnConnectionState.connected,
      );
    });

    test('auth failure means error', () {
      expect(
        WindowsVpnEngine.stateFromLogLine(
          'AUTH: Received control message: AUTH_FAILED',
        ),
        VpnConnectionState.error,
      );
    });

    test('TLS error means error', () {
      expect(
        WindowsVpnEngine.stateFromLogLine(
          'TLS Error: TLS key negotiation failed to occur within 60 seconds',
        ),
        VpnConnectionState.error,
      );
    });

    test('fatal error means error', () {
      expect(
        WindowsVpnEngine.stateFromLogLine(
          'Exiting due to fatal error',
        ),
        VpnConnectionState.error,
      );
    });

    test('ordinary log lines mean nothing', () {
      expect(
        WindowsVpnEngine.stateFromLogLine(
          'NOTE: --mute triggered...',
        ),
        isNull,
      );
      expect(
        WindowsVpnEngine.stateFromLogLine('Preserving previous TUN/TAP'),
        isNull,
      );
    });
  });

  group('configFileName', () {
    test('keeps a plain hostname and adds .ovpn', () {
      expect(
        WindowsVpnEngine.configFileName('vpn123456.opengw.net'),
        'vpn123456.opengw.net.ovpn',
      );
    });

    test('sanitizes unsafe characters', () {
      expect(
        WindowsVpnEngine.configFileName('vpn/a:b opengw.net'),
        'vpn_a_b_opengw.net.ovpn',
      );
    });
  });

  group('resolveOpenVpnExe', () {
    late Directory tmp;

    setUp(() {
      tmp = Directory.systemTemp.createTempSync('vpn_engine_windows_test');
    });

    tearDown(() {
      tmp.deleteSync(recursive: true);
    });

    test('prefers the bundled copy under openvpn/bin', () {
      final bin = Directory('${tmp.path}/openvpn/bin')..createSync(recursive: true);
      File('${bin.path}/openvpn.exe').writeAsStringSync('fake');
      expect(
        WindowsVpnEngine.resolveOpenVpnExe(exeDir: tmp.path),
        '${tmp.path}/openvpn/bin/openvpn.exe',
      );
    });

    test('falls back to openvpn/ next to the exe', () {
      final dir = Directory('${tmp.path}/openvpn')..createSync();
      File('${dir.path}/openvpn.exe').writeAsStringSync('fake');
      expect(
        WindowsVpnEngine.resolveOpenVpnExe(exeDir: tmp.path),
        '${tmp.path}/openvpn/openvpn.exe',
      );
    });

    test('falls back to openvpn.exe on PATH', () {
      final pathDir = Directory('${tmp.path}/path')..createSync();
      File('${pathDir.path}/openvpn.exe').writeAsStringSync('fake');
      expect(
        WindowsVpnEngine.resolveOpenVpnExe(
          exeDir: tmp.path,
          pathEnv: pathDir.path,
        ),
        '${pathDir.path}/openvpn.exe',
      );
    });

    test('returns null when there is no OpenVPN anywhere', () {
      expect(
        WindowsVpnEngine.resolveOpenVpnExe(exeDir: tmp.path, pathEnv: ''),
        isNull,
      );
    });
  });

  group('connect without a binary', () {
    test('returns false and reports error instead of throwing', () async {
      final tmp = Directory.systemTemp.createTempSync('vpn_engine_no_bin');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final engine = WindowsVpnEngine(exeDir: tmp.path, tempDir: tmp.path);
      final states = <VpnConnectionState>[];
      final sub = engine.stateStream.listen(states.add);
      addTearDown(sub.cancel);
      expect(await engine.connect(_server()), isFalse);
      expect(states, contains(VpnConnectionState.error));
      engine.dispose();
    });
  });
}
