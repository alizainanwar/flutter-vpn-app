import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Asks for the Android 13+ notification permission, so the
/// connection notification (country + live traffic, posted by the
/// VPN service) actually shows in the notification shade. The
/// permission is declared in the manifest, but without this
/// runtime request Android hides the notification.
///
/// Fire-and-forget: if the user denies it, the VPN still works,
/// just without the shade notification. Asked once per app run —
/// Android itself stops showing the dialog after repeated denials.
class NotificationPermission {
  static const _channel = MethodChannel('vpn_app/notifications');
  static bool _askedThisRun = false;

  static Future<void> requestIfNeeded() async {
    if (_askedThisRun) return;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    _askedThisRun = true;
    try {
      await _channel.invokeMethod<void>('requestPermission');
    } catch (_) {
      // No handler (tests, older build): notification stays
      // hidden, connection is unaffected.
    }
  }
}
