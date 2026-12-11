/// Web: no sockets, so no measured ping.
Future<int?> measureTcpPingMs(
  String ip, {
  int port = 443,
  Duration timeout = const Duration(seconds: 3),
}) async => null;
