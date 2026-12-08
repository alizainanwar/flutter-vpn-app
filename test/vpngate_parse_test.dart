import 'package:flutter_test/flutter_test.dart';
import 'package:vpn_app/models/vpn_server.dart';

const String sampleCsv = '''*vpn_servers
#HostName,IP,Score,Ping,Speed,CountryLong,CountryShort,NumVpnSessions,Uptime,TotalUsers,TotalTraffic,LogType,Operator,Message,OpenVPN_ConfigData_Base64
public-vpn-197,219.100.37.211,2909104,18,387797126,Japan,JP,114,3911658971,16462968,821763726650370,2weeks,Daiyuu Nobori,Academic Use Only.,aGVsbG8=
public-vpn-94,219.100.37.56,2681705,12,234197741,Japan,JP,90,3911625087,17002032,1186998035166721,2weeks,Daiyuu Nobori,Academic Use Only.,aGVsbG8=
bad-row,1.2.3.4
public-vpn-300,203.0.113.5,1000,45,50000000,Germany,DE,10,86400000,100,1000,2weeks,Operator,Hello, world,aGVsbG8=
''';

void main() {
  test('parses valid rows and skips marker, header and malformed rows', () {
    final servers = parseVpnGateCsv(sampleCsv);
    expect(servers.length, 3);
    expect(servers[0].hostname, 'public-vpn-197');
    expect(servers[0].ip, '219.100.37.211');
    expect(servers[0].country, 'Japan');
    expect(servers[0].countryCode, 'JP');
    expect(servers[0].ping, 18);
    expect(servers[0].speedBps, 387797126);
    expect(servers[0].sessions, 114);
    expect(servers[0].configBase64, 'aGVsbG8=');
  });

  test('handles a Message field that contains commas', () {
    final servers = parseVpnGateCsv(sampleCsv);
    final germany = servers.firstWhere((s) => s.country == 'Germany');
    expect(germany.ping, 45);
    expect(germany.configBase64, 'aGVsbG8=');
  });

  test('formats speed and uptime', () {
    final servers = parseVpnGateCsv(sampleCsv);
    expect(servers[0].speedText, '388 Mbps');
    expect(servers[0].uptimeText, '45 days');
    final germany = servers.firstWhere((s) => s.country == 'Germany');
    expect(germany.speedText, '50 Mbps');
    expect(germany.uptimeText, '1 day');
  });

  test('returns empty list for header-only csv', () {
    const csv = '*vpn_servers\n#HostName,IP,Score\n';
    expect(parseVpnGateCsv(csv), isEmpty);
  });

  test('fromCsvRow returns null for rows with too few fields', () {
    expect(VpnServer.fromCsvRow('a,b,c'), isNull);
    expect(VpnServer.fromCsvRow(''), isNull);
  });
}
