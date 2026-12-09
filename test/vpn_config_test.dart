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
}
