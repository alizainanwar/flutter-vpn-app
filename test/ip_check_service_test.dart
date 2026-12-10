import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vpn_app/services/ip_check_service.dart';

void main() {
  test('parses ip, country and org from ipinfo.io', () async {
    final client = MockClient(
      (_) async => http.Response(
        '{"ip": "103.152.178.63", "country": "JP", '
        '"org": "AS12345 SoftEther Corporation"}',
        200,
      ),
    );
    final service = IpCheckService(client: client);

    final info = await service.checkIp();

    expect(info, isNotNull);
    expect(info!.ip, '103.152.178.63');
    expect(info.countryCode, 'JP');
    expect(info.org, 'AS12345 SoftEther Corporation');
    expect(info.isPakistan, isFalse);
  });

  test('isPakistan is true for a PK country code', () async {
    final client = MockClient(
      (_) async => http.Response(
        '{"ip": "39.40.1.2", "country": "PK", "org": "AS1234 PTCL"}',
        200,
      ),
    );
    final service = IpCheckService(client: client);

    final info = await service.checkIp();

    expect(info, isNotNull);
    expect(info!.isPakistan, isTrue);
  });

  test('returns null on a failed response', () async {
    final client = MockClient((_) async => http.Response('error', 500));
    final service = IpCheckService(client: client);

    expect(await service.checkIp(), isNull);
  });

  test('returns null on bad json', () async {
    final client = MockClient((_) async => http.Response('not json', 200));
    final service = IpCheckService(client: client);

    expect(await service.checkIp(), isNull);
  });
}
