import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vpn_app/controllers/connection_controller.dart';
import 'package:vpn_app/controllers/nav_controller.dart';
import 'package:vpn_app/controllers/server_controller.dart';
import 'package:vpn_app/controllers/settings_controller.dart';
import 'package:vpn_app/screens/main_screen.dart';
import 'package:vpn_app/services/country_cache_store.dart';
import 'package:vpn_app/services/favorites_store.dart';
import 'package:vpn_app/services/voice_search.dart';
import 'package:vpn_app/services/vpngate_service.dart';

import 'fake_vpn_engine.dart';
import 'vpngate_parse_test.dart';

/// Fake recognizer: answers initialize with [initializeResult] and,
/// when [resultWords] is set, delivers it as a final result.
class FakeRecognizer implements SpeechRecognizer {
  FakeRecognizer({this.initializeResult = true, this.resultWords});

  final bool initializeResult;
  final String? resultWords;

  @override
  bool get isListening => false;

  @override
  Future<bool> initialize({void Function(String status)? onStatus}) async =>
      initializeResult;

  @override
  Future<void> listen({
    required void Function(String words, bool finalResult) onResult,
  }) async {
    final words = resultWords;
    if (words != null) onResult(words, true);
  }

  @override
  Future<void> stop() async {}
}

void main() {
  // GetStorage needs a documents dir; path_provider has no test
  // implementation, so point it at a temp dir.
  setUpAll(() async {
    final tempDir = await Directory.systemTemp.createTemp('vpn_test');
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

  Future<void> pumpApp(WidgetTester tester, FakeRecognizer fake) async {
    final client = MockClient((_) async => http.Response(sampleCsv, 200));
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
    Get.put<VoiceSearchService>(VoiceSearchService(recognizer: fake));
    final connection = ConnectionController(
      engine: FakeVpnEngine(),
      servers: controller,
    );
    Get.put<ConnectionController>(connection);
    controller.onInit();
    connection.onInit();

    await tester.pumpWidget(
      const GetMaterialApp(home: MainScreen()),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('mic with no recognizer shows the unavailable message',
      (tester) async {
    await pumpApp(
      tester,
      FakeRecognizer(initializeResult: false),
    );

    await tester.tap(find.byTooltip('Servers'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.mic));
    await tester.pumpAndSettle();

    expect(
      find.text('Voice search is not available yet.'),
      findsOneWidget,
    );
  });

  testWidgets('spoken words filter the server list', (tester) async {
    await pumpApp(
      tester,
      FakeRecognizer(resultWords: 'germany'),
    );

    await tester.tap(find.byTooltip('Servers'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.mic));
    await tester.pumpAndSettle();
    // Search is debounced (300 ms) — advance past it.
    await tester.pump(const Duration(milliseconds: 400));

    // The heard words land in the field and filter the list.
    expect(find.text('germany'), findsOneWidget);
    expect(find.text('Germany'), findsOneWidget);
    expect(find.text('Japan'), findsNothing);
  });
}
