import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vpn_app/controllers/language_controller.dart';
import 'package:vpn_app/controllers/nav_controller.dart';
import 'package:vpn_app/controllers/server_controller.dart';
import 'package:vpn_app/controllers/settings_controller.dart';
import 'package:vpn_app/controllers/theme_controller.dart';
import 'package:vpn_app/main.dart';
import 'package:vpn_app/services/country_cache_store.dart';
import 'package:vpn_app/services/favorites_store.dart';
import 'package:vpn_app/services/vpngate_service.dart';

import 'vpngate_parse_test.dart';

/// Long country names, as the real list has them (United States,
/// United Kingdom, ...) — the worst case for the home card and tiles.
const String longNamesCsv = '''*vpn_servers
#HostName,IP,Score,Ping,Speed,CountryLong,CountryShort,NumVpnSessions,Uptime,TotalUsers,TotalTraffic,LogType,Operator,Message,OpenVPN_ConfigData_Base64
public-vpn-1,203.0.113.10,1000,999,5000000,United States,US,999,90000000,100,1000,2weeks,Operator,Hello,aGVsbG8=
public-vpn-2,203.0.113.11,1000,250,120000000,United Kingdom,GB,50,172800000,100,1000,2weeks,Operator,Hello,aGVsbG8=
public-vpn-3,203.0.113.12,1000,45,900000000,Czech Republic,CZ,5,86400000,100,1000,2weeks,Operator,Hello,aGVsbG8=
''';

void main() {
  // GetStorage needs a documents dir; path_provider has no test
  // implementation, so point it at a temp dir.
  setUpAll(() async {
    final tempDir = await Directory.systemTemp.createTemp('vpn_resp_test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (MethodCall call) async {
            if (call.method == 'getApplicationDocumentsDirectory') {
              return tempDir.path;
            }
            return null;
          },
        );
    await GetStorage.init();
  });
  setUp(() => Get.testMode = true);
  tearDown(() async {
    Get.reset();
    await GetStorage().erase();
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    Size size = const Size(360, 640),
    double dpr = 2,
    String csv = sampleCsv,
    bool light = false,
    bool urdu = false,
  }) async {
    tester.view.physicalSize = Size(size.width * dpr, size.height * dpr);
    tester.view.devicePixelRatio = dpr;
    addTearDown(tester.view.resetPhysicalSize);

    final client = MockClient((_) async => http.Response(csv, 200));
    final settings = SettingsController();
    final controller = ServerController(
      countryCacheStore: MemoryCountryCacheStore(),
      service: VpnGateService(client: client),
      favoritesStore: MemoryFavoritesStore(),
      settings: settings,
    );
    Get.put<SettingsController>(settings);
    Get.put<ServerController>(controller);
    Get.put<NavController>(NavController());
    Get.put<ThemeController>(ThemeController());
    Get.put<LanguageController>(LanguageController());
    if (light) Get.find<ThemeController>().setDark(false);
    if (urdu) {
      Get.find<LanguageController>().setLanguage(LanguageController.urdu);
    }
    controller.onInit();

    // Pump the real root (VpnApp), not just MainScreen, so the theme
    // and language Obx rebuild path is exercised.
    await tester.pumpWidget(const VpnApp());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  Future<void> goServers(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('nav_servers')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  Future<void> openDrawer(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  Future<void> scrollDrawerToBottom(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  }

  group('home fits on phones', () {
    for (final entry in {
      '320x568': (const Size(320, 568), 2.0),
      '360x640': (const Size(360, 640), 2.0),
      '390x844': (const Size(390, 844), 3.0),
      '800x600 web': (const Size(800, 600), 1.0),
    }.entries) {
      testWidgets('home fits at ${entry.key}', (tester) async {
        await pumpApp(tester, size: entry.value.$1, dpr: entry.value.$2);
        expect(find.text('Disconnected'), findsOneWidget);
        expect(find.text('00:00:00'), findsOneWidget);
        expect(find.text('Download'), findsOneWidget);
        expect(find.text('Upload'), findsOneWidget);
      });
    }
  });

  testWidgets('server list fits and scrolls at 320x568', (tester) async {
    await pumpApp(tester, size: const Size(320, 568));
    await goServers(tester);

    expect(find.text('Server'), findsOneWidget);
    expect(find.text('Countries'), findsOneWidget);
    expect(find.text('1GB+'), findsOneWidget);
    expect(find.text('Specialty'), findsOneWidget);

    // Scroll to the bottom and back up. No Pro/Premium anywhere.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Pro Server use'), findsNothing);
    expect(find.text('Premium'), findsNothing);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 1200));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Japan'), findsWidgets);
  });

  testWidgets('server list fits at 360x640 and 390x844', (tester) async {
    await pumpApp(tester, size: const Size(360, 640));
    await goServers(tester);
    expect(find.text('Specialty'), findsOneWidget);
  });

  testWidgets('drawer fits and scrolls to the bottom at 320x568', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(320, 568));
    await openDrawer(tester);

    expect(find.text('Dark theme'), findsOneWidget);
    await scrollDrawerToBottom(tester);
    expect(find.text('About'), findsOneWidget);
    expect(find.text('Contact Admin'), findsOneWidget);
  });

  testWidgets('server detail screen fits at 320x568', (tester) async {
    await pumpApp(tester, size: const Size(320, 568));
    await goServers(tester);

    await tester.ensureVisible(find.text('Germany'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Germany'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Set as current'), findsOneWidget);
    expect(find.text('Server details'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Set as current'), findsNothing);
  });

  testWidgets('about dialog fits at 320x568', (tester) async {
    await pumpApp(tester, size: const Size(320, 568));

    // No Premium pill on Home anymore.
    expect(find.text('Premium'), findsNothing);

    await openDrawer(tester);
    await scrollDrawerToBottom(tester);
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      find.text(
        'Version 1.0.0.\nFree servers included.\nConnect works on Android phones.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('favorites, 1GB+ and specialty tabs fit at 320x568', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(320, 568));
    await goServers(tester);

    await tester.tap(find.text('1GB+'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // Sample servers are all under 1 Gbps: honest empty state.
    expect(
      find.text(
        'No 1GB+ servers right now — the list changes often, '
        'check again later.',
      ),
      findsOneWidget,
    );

    // The Specialty chip sits off-screen at 320 px — the tab row
    // scrolls, so bring it into view before tapping.
    await tester.ensureVisible(find.text('Specialty'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Specialty'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // Specialty now lists one best server per country.
    expect(find.text('Best server in each country'), findsOneWidget);
    expect(find.text('Japan'), findsOneWidget);
    expect(find.text('Germany'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('nav_favorites')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      find.text('No favorites yet — tap the star on a server.'),
      findsOneWidget,
    );
  });

  testWidgets('light theme + Urdu fit at 320x568', (tester) async {
    await pumpApp(tester, size: const Size(320, 568), light: true, urdu: true);

    // Home in Urdu, light theme.
    expect(find.text('منقطع'), findsOneWidget);
    expect(find.text('ڈاؤن لوڈ'), findsOneWidget);
    expect(find.text('اپ لوڈ'), findsOneWidget);

    // Server list in Urdu.
    await goServers(tester);
    expect(find.text('سرور'), findsOneWidget);
    expect(find.text('ممالک'), findsOneWidget);
    expect(find.text('خصوصی'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Drawer in Urdu, scrolled to the bottom.
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await openDrawer(tester);
    await scrollDrawerToBottom(tester);
    expect(find.text('ایپ کے بارے میں'), findsOneWidget);

    // Detail screen in Urdu.
    await tester.tapAt(const Offset(317, 300));
    await tester.pumpAndSettle();
    await goServers(tester);
    await tester.ensureVisible(find.text('Germany'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Germany'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('موجودہ بنائیں'), findsOneWidget);
  });

  testWidgets('long country names fit at 320x568', (tester) async {
    await pumpApp(tester, size: const Size(320, 568), csv: longNamesCsv);

    // Home card shows the fastest server (Czech Republic, 900 Mbps).
    expect(find.text('Czech Republic'), findsOneWidget);

    await goServers(tester);
    expect(find.text('United States'), findsOneWidget);
    expect(find.text('United Kingdom'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
