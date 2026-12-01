import 'package:bouga/features/links/data/waqt_bridge_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('bouga/waqt');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test('note keeps the group, title, link and note in that order', () {
    final text = WaqtBridgeService.composeNote(
      title: 'شرح الانتقالات في المونتاج',
      url: 'https://youtube.com/watch?v=K1x',
      note: 'فكرة الانتقالات دي عايز أطبقها في كادر',
      category: 'مونتاج',
    );
    expect(text.split('\n'), [
      'من بُؤجة · مونتاج',
      'شرح الانتقالات في المونتاج',
      'https://youtube.com/watch?v=K1x',
      '',
      'فكرة الانتقالات دي عايز أطبقها في كادر',
    ]);
  });

  test('a link without a note still sends its address', () {
    expect(
        WaqtBridgeService.composeNote(
            title: 'مقال', url: 'https://example.com/a'),
        'من بُؤجة\nمقال\nhttps://example.com/a');
  });

  test('sends the composed text over the waqt channel', () async {
    String? sent;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'sendNote') {
        sent = (call.arguments as Map)['text'] as String?;
        return 'sent';
      }
      return null;
    });
    final result = await WaqtBridgeService().send('ملاحظة');
    expect(sent, 'ملاحظة');
    expect(result, WaqtSendResult.sent);
  });

  test('a phone without Waqt reports not installed instead of failing',
      () async {
    messenger.setMockMethodCallHandler(channel, (call) async => 'not_installed');
    expect(await WaqtBridgeService().send('ملاحظة'),
        WaqtSendResult.notInstalled);
  });

  test('other platforms never call the Android channel', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    expect(await WaqtBridgeService().send('ملاحظة'),
        WaqtSendResult.unsupported);
  });
}
