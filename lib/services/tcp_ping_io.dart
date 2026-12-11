import 'dart:io';

Future<int?> measureTcpPingMs(
  String ip, {
  int port = 443,
  Duration timeout = const Duration(seconds: 3),
}) async {
  final watch = Stopwatch()..start();
  Socket? socket;
  try {
    socket = await Socket.connect(ip, port, timeout: timeout);
    watch.stop();
    return watch.elapsedMilliseconds;
  } catch (_) {
    return null;
  } finally {
    socket?.destroy();
  }
}
