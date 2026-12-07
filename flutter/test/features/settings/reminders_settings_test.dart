import 'package:bouga/features/settings/presentation/settings_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _channel = MethodChannel('bouga/reminders');

/// The Android adapter owns the reminder state. These tests stand in for it so
/// the settings surface can be checked without a device.
class _ReminderHost {
  _ReminderHost({this.enabled = false, this.days = 3, this.permission = true});

  bool enabled;
  int days;
  bool permission;
  final calls = <MethodCall>[];

  Map<Object?, Object?> get state => {
        'enabled': enabled && permission,
        'days': days,
        'permission': permission,
      };

  Future<Object?> handle(MethodCall call) async {
    calls.add(call);
    switch (call.method) {
      case 'state':
      case 'initialize':
        return state;
      case 'set':
        final args = (call.arguments as Map).cast<Object?, Object?>();
        days = args['days'] as int;
        enabled = args['enabled'] == true && permission;
        return state;
    }
    throw MissingPluginException('Unsupported reminder call ${call.method}');
  }

  List<MethodCall> saves() =>
      calls.where((call) => call.method == 'set').toList();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<_ReminderHost> pumpSettings(WidgetTester tester,
      {bool enabled = false, int days = 3, bool permission = true}) async {
    final host =
        _ReminderHost(enabled: enabled, days: days, permission: permission);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, host.handle);
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null));
    await tester.pumpWidget(MaterialApp(
      home: SettingsPage(
          onImportBackup: () async {}, onExportBackup: () async {}),
    ));
    await tester.pumpAndSettle();
    return host;
  }

  testWidgets('shows the reminder state the app already saved', (tester) async {
    await pumpSettings(tester, enabled: true, days: 7);

    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isTrue);
    expect(find.text('7 أيام'), findsOneWidget);
  });

  testWidgets('turning reminders on saves three days as the default',
      (tester) async {
    final host = await pumpSettings(tester);

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    expect(host.saves(), hasLength(1));
    expect(host.saves().single.arguments, {'enabled': true, 'days': 3});
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isTrue);
  });

  testWidgets('changing the duration keeps reminders on', (tester) async {
    final host = await pumpSettings(tester, enabled: true, days: 3);

    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('14 يوم').last);
    await tester.pumpAndSettle();

    expect(host.saves().single.arguments, {'enabled': true, 'days': 14});
    expect(find.text('14 يوم'), findsOneWidget);
  });

  testWidgets('turning reminders off is saved without touching the duration',
      (tester) async {
    final host = await pumpSettings(tester, enabled: true, days: 7);

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    expect(host.saves().single.arguments, {'enabled': false, 'days': 7});
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isFalse);
  });

  testWidgets(
      'explains a blocked notification permission instead of claiming on',
      (tester) async {
    await pumpSettings(tester, permission: false);

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isFalse);
    expect(
        find.text(
            'الإشعارات مقفولة. اسمح لبؤجة بالإشعارات من إعدادات الموبايل.'),
        findsOneWidget);
  });

  testWidgets('states that links with an unknown read state are never counted',
      (tester) async {
    await pumpSettings(tester);

    expect(find.textContaining('مش معروف اتفتحت ولا لأ'), findsOneWidget);
  });

  testWidgets('labels each duration option in Arabic', (tester) async {
    await pumpSettings(tester);

    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();

    expect(find.text('يوم واحد'), findsOneWidget);
    expect(find.text('يومين'), findsOneWidget);
    expect(find.text('30 يوم'), findsOneWidget);
  });
}
