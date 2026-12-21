import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:oasx/modules/common/models/storage_key.dart';
import 'package:oasx/service/script_service.dart';
import 'package:oasx/service/websocket_service.dart';

class _PinTestScriptService extends ScriptService {
  @override
  // Fixture initialization deliberately omits production network subscriptions.
  // ignore: must_call_super
  Future<void> onInit() async {}

  @override
  // Fixture cleanup deliberately omits production runtime shutdown.
  // ignore: must_call_super
  Future<void> onClose() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final temp = Directory.systemTemp.createTempSync('oasx-script-pin-');

  setUpAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => temp.path,
        );
    await GetStorage('GetStorage', temp.path).initStorage;
  });

  setUp(() {
    Get.reset();
    Get.put(WebSocketService());
  });

  tearDown(() async {
    await GetStorage().remove(StorageKey.pinnedScriptList.name);
    Get.reset();
  });

  _PinTestScriptService createService() {
    final service = Get.put(_PinTestScriptService());
    service.syncScriptOrder(const ['alpha', 'beta', 'gamma']);
    return service;
  }

  test(
    'pins multiple scripts before unpinned scripts and persists the order',
    () {
      final service = createService();

      service.setScriptPinned('beta', true);
      service.setScriptPinned('gamma', true);

      expect(service.scriptOrderList, ['beta', 'gamma', 'alpha']);
      expect(service.pinnedScriptList, ['beta', 'gamma']);
      expect(
        jsonDecode(
          GetStorage().read(StorageKey.pinnedScriptList.name) as String,
        ),
        ['beta', 'gamma'],
      );

      service.setScriptPinned('beta', false);
      expect(service.scriptOrderList, ['gamma', 'beta', 'alpha']);
    },
  );

  test('renaming and deleting a script maintain pin state consistently', () {
    final service = createService();
    service.setScriptPinned('beta', true);

    service.replacePinnedScript('beta', 'renamed');
    expect(service.isScriptPinned('renamed'), isTrue);
    expect(service.isScriptPinned('beta'), isFalse);

    service.removePinnedScript('renamed');
    expect(service.pinnedScriptList, isEmpty);
    expect(service.isScriptPinned('renamed'), isFalse);
  });
}
