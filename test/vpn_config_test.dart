import 'package:flutter_test/flutter_test.dart';
import 'package:vpn_app/services/vpn_engine.dart';

const _udpConfig = '''
client
dev tun
proto udp
remote 203.0.113.10 1194
resolv-retry infinite
''';

void main() {
  test('UDP is the config as shipped', () {
    expect(applyProtocol(_udpConfig, useTcp: false), _udpConfig);
  });

  test('UDP converts a TCP config to UDP 1194', () {
    const tcpConfig = '''
client
dev tun
proto tcp
remote 103.152.178.63 443
resolv-retry infinite
''';
    final out = applyProtocol(tcpConfig, useTcp: false);
    expect(out, contains('proto udp'));
    expect(out, isNot(contains('proto tcp')));
    expect(out, contains('remote 103.152.178.63 1194'));
    expect(out, isNot(contains('443')));
  });

  test('UDP adds a proto line when the config has none', () {
    const noProto = 'client\nremote 203.0.113.10 1194\n';
    expect(
      applyProtocol(noProto, useTcp: false),
      contains('proto udp'),
    );
  });

  test('TCP switches proto and the remote port', () {
    final out = applyProtocol(_udpConfig, useTcp: true);
    expect(out, contains('proto tcp'));
    expect(out, isNot(contains('proto udp')));
    expect(out, contains('remote 203.0.113.10 443'));
    expect(out, isNot(contains('1194')));
  });

  test('TCP adds a proto line when the config has none', () {
    const noProto = 'client\nremote 203.0.113.10 1194\n';
    expect(
      applyProtocol(noProto, useTcp: true),
      contains('proto tcp'),
    );
  });

  test('prepareConfig routes all traffic and sets public DNS', () {
    final out = prepareConfig(_udpConfig, useTcp: false);
    expect(out, contains('redirect-gateway def1'));
    expect(out, contains('dhcp-option DNS 1.1.1.1'));
    expect(out, contains('dhcp-option DNS 8.8.8.8'));
    // UDP config itself untouched.
    expect(out, contains('proto udp'));
    expect(out, contains('remote 203.0.113.10 1194'));
  });

  test('prepareConfig does not duplicate routing or DNS', () {
    const withRouting = '''
client
proto udp
remote 203.0.113.10 1194
redirect-gateway def1
dhcp-option DNS 9.9.9.9
''';
    final out = prepareConfig(withRouting, useTcp: false);
    expect('redirect-gateway'.allMatches(out).length, 1);
    expect('dhcp-option DNS'.allMatches(out).length, 1);
    expect(out, contains('dhcp-option DNS 9.9.9.9'));
    expect(out, isNot(contains('1.1.1.1')));
  });

  test('prepareConfig applies TCP and routing together', () {
    final out = prepareConfig(_udpConfig, useTcp: true);
    expect(out, contains('proto tcp'));
    expect(out, contains('remote 203.0.113.10 443'));
    expect(out, contains('redirect-gateway def1'));
    expect(out, contains('dhcp-option DNS 1.1.1.1'));
  });

  test('prepareConfig blocks IPv6 so it cannot bypass the tunnel', () {
    final out = prepareConfig(_udpConfig, useTcp: false);
    expect(out, contains('block-ipv6'));
  });

  test('prepareConfig does not duplicate block-ipv6', () {
    const withBlock = '''
client
proto udp
remote 203.0.113.10 1194
block-ipv6
''';
    final out = prepareConfig(withBlock, useTcp: false);
    expect('block-ipv6'.allMatches(out).length, 1);
  });

  test('prepareConfig adds CBC fallback for old cipher configs', () {
    // Third-source shape: AES-256-CBC pinned, no data-ciphers.
    const cbc = '''
client
dev tun
proto tcp
remote 203.0.113.90 443
auth SHA512
cipher AES-256-CBC
''';
    final out = prepareConfig(cbc, useTcp: true, fixedProtocol: true);
    expect(out, contains('data-ciphers AES-256-GCM'));
    expect(out, contains('data-ciphers-fallback AES-256-CBC'));
    expect(out, contains('redirect-gateway def1'));
  });

  test('prepareConfig leaves GCM configs without CBC lines', () {
    const gcm = '''
client
proto tcp
remote 203.0.113.16 443
cipher AES-256-GCM
data-ciphers AES-256-GCM:AES-128-GCM
''';
    final out = prepareConfig(gcm, useTcp: true, fixedProtocol: true);
    expect(out, isNot(contains('data-ciphers-fallback')));
  });

  test('fixedProtocol keeps the shipped proto and port', () {
    // Second-source config: TCP 443 with a login. The UDP setting
    // must not rewrite it to UDP 1194 — that port is not listening.
    const fixed = '''
client
dev tun1
proto tcp
remote 203.0.113.16 443
auth-user-pass
redirect-gateway
''';
    final out = prepareConfig(
      fixed,
      useTcp: false,
      fixedProtocol: true,
    );
    expect(out, contains('proto tcp'));
    expect(out, contains('remote 203.0.113.16 443'));
    expect(out, isNot(contains('1194')));
    // Bare redirect-gateway upgraded to def1, not duplicated.
    // DNS + IPv6 added.
    expect('redirect-gateway'.allMatches(out).length, 1);
    expect(out, contains('redirect-gateway def1'));
    expect(out, contains('dhcp-option DNS 1.1.1.1'));
    expect(out, contains('block-ipv6'));
  });
}
