// Measures how long a TCP connect to a server takes, in
// milliseconds — the honest "ping" for servers whose list does
// not publish one. Null when the connect fails or times out.
// Web has no sockets, so the stub there always returns null.
export 'tcp_ping_io.dart'
    if (dart.library.js_interop) 'tcp_ping_stub.dart';
