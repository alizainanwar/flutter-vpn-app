import 'package:get/get.dart';

import '../controllers/language_controller.dart';

/// Map-based app strings. Same getter pattern as AppColors: English
/// by default, Urdu when LanguageController says so. Falls back to
/// English when the controller is not registered yet (e.g. older
/// widget tests). No flutter_localizations/ARB setup.
class AppStrings {
  AppStrings._();

  static bool get _isUrdu {
    if (!Get.isRegistered<LanguageController>()) return false;
    return Get.find<LanguageController>().isUrdu;
  }

  // Bottom nav.
  static String get home => _isUrdu ? 'ہوم' : 'Home';
  static String get servers => _isUrdu ? 'سرورز' : 'Servers';
  static String get favorites => _isUrdu ? 'پسندیدہ' : 'Favorites';

  // Home.
  static String get disconnected => _isUrdu ? 'منقطع' : 'Disconnected';
  static String get connected => _isUrdu ? 'منسلک' : 'Connected';
  static String get connecting => _isUrdu ? 'کنیکٹ ہو رہا ہے…' : 'Connecting…';
  static String get connectionFailed =>
      _isUrdu ? 'کنیکشن ناکام' : 'Connection failed';
  static String get tapToConnect => _isUrdu
      ? 'کنیکٹ کرنے کے لیے پاور بٹن دبائیں'
      : 'Tap the power button to connect';
  // Shown under the IP line when the visible address is still in
  // Pakistan: the traffic is leaking past the tunnel.
  static String get ipNotRouted => _isUrdu
      ? 'IP ابھی پاکستان کا ہے — ٹریفک VPN سے نہیں جا رہا'
      : 'IP is still Pakistan — traffic is NOT going through the VPN';
  // Shown under the power button while connecting, naming the
  // server being tried — so "Connecting..." is never a black box.
  static String connectingTo(String country) =>
      _isUrdu ? '$country سے کنیکٹ ہو رہا ہے…' : 'Connecting to $country…';
  // Shown when the public-IP lookup itself failed (tap to retry).
  static String get ipCheckFailed => _isUrdu
      ? 'IP چیک نہیں ہو سکی — دوبارہ کوشش کے لیے دبائیں'
      : "Couldn't check IP — tap to retry";
  static String get permissionDenied => _isUrdu
      ? 'وی پی این کی اجازت نہیں ملی۔'
      : 'VPN permission was refused.';
  static String get couldNotConnect => _isUrdu
      ? 'کنیکٹ نہیں ہو سکا۔ کوئی اور سرور آزمائیں۔'
      : 'Could not connect. Try another server.';
  static String get noServerPicked =>
      _isUrdu ? 'ابھی کوئی سرور نہیں چنا۔' : 'No server picked yet.';
  static String get webPreviewNoConnect => _isUrdu
      ? 'کنیکٹ اینڈرائیڈ ایپ میں ہوتا ہے — ویب ورژن صرف پیش نظارہ ہے۔'
      : 'Connect works in the Android app — the web version is a preview only.';
  static String get download => _isUrdu ? 'ڈاؤن لوڈ' : 'Download';
  static String get upload => _isUrdu ? 'اپ لوڈ' : 'Upload';
  static String get premium => _isUrdu ? 'پریمیم' : 'Premium';
  static String get premiumBody => _isUrdu
      ? 'پریمیم سرورز کے لیے سبسکرپشن چاہیے۔'
      : 'Premium servers need a subscription.';
  static String get loadingServers =>
      _isUrdu ? 'سرورز لوڈ ہو رہے ہیں…' : 'Loading servers…';
  static String get couldNotLoadServers =>
      _isUrdu ? 'سرورز لوڈ نہیں ہو سکے۔' : 'Could not load servers.';
  static String get retry =>
      _isUrdu ? 'دوبارہ کوشش کریں' : 'Retry';
  static String get noServersFound =>
      _isUrdu ? 'کوئی سرور نہیں ملا۔' : 'No servers found.';

  // Server screen.
  static String get server => _isUrdu ? 'سرور' : 'Server';
  static String get serverSettings =>
      _isUrdu ? 'سرور سیٹنگز' : 'Server Settings';
  static String get sortBy => _isUrdu ? 'ترتیب' : 'Sort by';
  static String get refreshServers =>
      _isUrdu ? 'سرورز تازہ کریں' : 'Refresh servers';
  static String get bestInEachCountry =>
      _isUrdu ? 'ہر ملک کا بہترین سرور' : 'Best server in each country';
  static String get countries => _isUrdu ? 'ممالک' : 'Countries';
  static String get devices => _isUrdu ? 'ڈیوائسز' : 'Devices';
  static String get specialty => _isUrdu ? 'خصوصی' : 'Specialty';
  static String get searchHint => _isUrdu ? 'تلاش کریں…' : 'Search…';
  static String get listening =>
      _isUrdu ? 'سن رہا ہوں…' : 'Listening…';
  static String get voiceSearchNotAvailable => _isUrdu
      ? 'وائس سرچ ابھی دستیاب نہیں ہے۔'
      : 'Voice search is not available yet.';
  static String get freeUseForYou =>
      _isUrdu ? 'آپ کے لیے مفت' : 'Free use for you';
  static String get proServerUse => _isUrdu ? 'پرو سرور' : 'Pro Server use';
  static String get proCard => _isUrdu
      ? 'پرو سرورز کے لیے سبسکرپشن چاہیے اور وہ مفت فہرست میں نہیں ہیں۔'
      : 'Pro servers need a subscription and are not part of the free list.';
  static String get setAsCurrent =>
      _isUrdu ? 'موجودہ بنائیں' : 'Set as current';
  static String get favoritesOnly =>
      _isUrdu ? 'صرف پسندیدہ' : 'Favorites only';
  static String get noFavoritesYet => _isUrdu
      ? 'ابھی کوئی پسندیدہ نہیں — کسی سرور پر اسٹار دبائیں۔'
      : 'No favorites yet — tap the star on a server.';
  static String get noServersMatch => _isUrdu
      ? 'آپ کی تلاش سے کوئی سرور نہیں ملا۔'
      : 'No servers match your search.';
  static String get noDevicesYet =>
      _isUrdu ? 'ابھی کوئی ڈیوائس منسلک نہیں' : 'No devices linked yet';
  static String get linkDeviceMessage => _isUrdu
      ? 'کنیکٹ کرتے وقت ڈیوائس منسلک کریں۔'
      : 'Link a device when you connect.';
  static String get tryAgain => _isUrdu ? 'دوبارہ کوشش کریں' : 'Try again';

  // Sort chips.
  static String get fastest => _isUrdu ? 'تیز ترین' : 'Fastest';
  static String get lowestPing => _isUrdu ? 'کم ترین پنگ' : 'Lowest ping';
  static String get countryAZ => _isUrdu ? 'ملک ا تا ی' : 'Country A–Z';

  // Server detail rows.
  static String get ip => 'IP';
  static String get ping => _isUrdu ? 'پنگ' : 'Ping';
  static String get speed => _isUrdu ? 'رفتار' : 'Speed';
  static String get sessions => _isUrdu ? 'سیشنز' : 'Sessions';
  static String get uptime => _isUrdu ? 'اپ ٹائم' : 'Uptime';

  // Drawer.
  static String get appearance => _isUrdu ? 'ظاہری شکل' : 'Appearance';
  static String get darkTheme => _isUrdu ? 'ڈارک تھیم' : 'Dark theme';
  static String get light => _isUrdu ? 'لائٹ' : 'Light';
  static String get dark => _isUrdu ? 'ڈارک' : 'Dark';
  static String get connection => _isUrdu ? 'کنکشن' : 'Connection';
  static String get killSwitch => _isUrdu ? 'کل سوئچ' : 'Kill switch';
  static String get killSwitchSub => _isUrdu
      ? 'وی پی این بند ہو تو انٹرنیٹ روک دیں'
      : 'Block internet if the VPN drops';
  static String get openSystemVpnSettings => _isUrdu
      ? 'سسٹم وی پی این سیٹنگز کھولیں'
      : 'Open system VPN settings';
  static String get killSwitchSystemNote => _isUrdu
      ? 'اینڈرائیڈ پر یہ سسٹم کی "Block connections without VPN" سیٹنگ ہے۔'
      : 'On Android this is the system "Block connections without VPN" setting.';
  static String get autoConnect => _isUrdu ? 'خودکار کنیکٹ' : 'Auto-connect';
  static String get autoConnectSub =>
      _isUrdu ? 'ایپ کھلتے ہی کنیکٹ کریں' : 'Connect on app start';
  static String get favoritesFirst =>
      _isUrdu ? 'پسندیدہ پہلے' : 'Favorites first';
  static String get favoritesFirstSub => _isUrdu
      ? 'پسندیدہ سرورز اوپر دکھائیں'
      : 'Show favorite servers at the top';
  static String get protocol => _isUrdu ? 'پروٹوکول' : 'Protocol';
  static String get language => _isUrdu ? 'زبان' : 'Language';
  static String get support => _isUrdu ? 'سپورٹ' : 'Support';
  static String get contactAdmin =>
      _isUrdu ? 'ایڈمن سے رابطہ' : 'Contact Admin';
  static String get shareApp => _isUrdu ? 'ایپ شیئر کریں' : 'Share app';
  static String get info => _isUrdu ? 'معلومات' : 'Info';
  static String get privacyPolicy =>
      _isUrdu ? 'پرائیویسی پالیسی' : 'Privacy Policy';
  static String get privacyBody => _isUrdu
      ? 'وی پی این مفت عوامی سرورز کے لیے ایک مفت کلائنٹ ہے۔ ایپ آپ کا '
          'براؤزنگ ڈیٹا جمع نہیں کرتی۔ سرور رضاکار چلاتے ہیں، اس لیے رفتار '
          'اور دستیابی مختلف ہو سکتی ہے۔ ایپ صرف آپ کی سیٹنگز اور پسندیدہ '
          'چیزیں آپ کے ڈیوائس پر محفوظ کرتی ہے۔'
      : 'VPN is a free client for free public servers. The app does '
          'not collect your browsing data. Servers are run by '
          'volunteers, so speed and availability vary. The app only '
          'stores your settings and favorites on your device.';
  static String get helpFaq => _isUrdu ? 'مدد / سوالات' : 'Help / FAQ';
  static String get helpBody => _isUrdu
      ? 'مفت سرورز: فہرست سے کوئی بھی سرور چنیں — کسی اکاؤنٹ کی ضرورت نہیں۔\n\n'
          'کنیکٹ: اینڈرائیڈ اور ونڈوز ایپس اوپن وی پی این سے کنیکٹ ہوتی ہیں؛ '
          'ویب ورژن صرف پیش نظارہ ہے۔\n\n'
          'مسئلہ ہو؟ سپورٹ سیکشن سے ایڈمن سے رابطہ کریں۔'
      : 'Free servers: pick any server from the list — no account '
          'needed.\n\nConnect: the Android and Windows apps connect '
          'with OpenVPN; the web version is a preview only.\n\nStuck? '
          'Contact the admin from the Support section.';
  static String get about => _isUrdu ? 'ایپ کے بارے میں' : 'About';
  static String get aboutBody => _isUrdu
      ? 'ورژن 1.0.0۔\nمفت سرورز شامل ہیں۔\nکنیکٹ اینڈرائیڈ فون پر ہوتا ہے۔'
      : 'Version 1.0.0.\nFree servers included.\nConnect works on Android phones.';

  // Shared.
  static String get close => _isUrdu ? 'بند کریں' : 'Close';
  static String emailAdmin(String email) =>
      _isUrdu ? 'ایڈمن کو ای میل کریں: $email' : 'Email the admin: $email';
}
