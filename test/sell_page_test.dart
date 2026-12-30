import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:eid_nfc/eid_nfc.dart' show NfcAvailability;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyundai_track/core/device/id_card/nfc_id_card_reader.dart';
import 'package:hyundai_track/features/dealer/sales/sell_page.dart';
import 'package:hyundai_track/providers.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app.dart';
import 'support/fake_server.dart';
import 'support/made_up_camera.dart';
import 'support/made_up_card.dart';

/// Selling a car from the camera to the form, with a made-up card on a made-up phone.
void main() {
  late FakeServer server;
  late MadeUpCamera camera;

  /// What the app asked of Android.
  late List<(String, Object?)> asked;

  setUp(() {
    asked = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('iq.hyundai.hyundai_track/phone'), (call) async => asked.add((call.method, call.arguments)));
    CameraPlatform.instance = camera = MadeUpCamera('test/support/id_card_back.jpg');
    server = FakeServer()
      ..reply('GET dealer/offers', <Object>[])
      ..reply('GET dealer/cars/car-1', {
        'car': {
          'id': 'car-1',
          'chassisNumber': 'KMHS281CBRU104577',
          'model': 'سنتافي',
          'type': 'SUV',
          'color': 'أسود',
          'modelYear': 2026,
          'status': 'AtDealer',
          'warehouseName': 'مخزن بغداد',
          'onConsignment': false,
          'location': 'معرض الرافدين',
          'statusSinceUtc': '2026-12-01T09:00:00Z',
        },
        'log': {'movements': <Object>[]},
      });
  });

  Future<void> sell(WidgetTester tester, MadeUpPhone phone) async {
    await showPage(tester, server, const SellPage('car-1'),
        overrides: [idCardReaderProvider.overrideWithValue(NfcIdCardReader(driver: phone, pause: Duration.zero))]);
    await tester.tap(find.text('فتح الكاميرا'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  String valueOf(WidgetTester tester, String label) =>
      tester.widget<EditableText>(find.descendant(of: find.widgetWithText(TextFormField, label), matching: find.byType(EditableText))).controller.text;

  testWidgets('the camera finds the card, the chip is read, and the name and number are locked', (tester) async {
    await sell(tester, MadeUpPhone([MadeUpCard()]));
    await waitFor(tester, find.text('من البطاقة الوطنية'));
    expect(camera.photos, 1);
    expect(valueOf(tester, 'الاسم الثلاثي'), 'علي حسن كاظم');
    expect(valueOf(tester, 'رقم البطاقة الوطنية'), '199012345678');
    expect(find.text('بيانات البطاقة تُقرأ من الشريحة ولا يمكن تعديلها.'), findsOneWidget);
  });

  testWidgets('a card that is not read can be tried again with the same photo', (tester) async {
    final phone = MadeUpPhone([for (var i = 0; i < 3; i++) MadeUpCard()..staysFor = 5, MadeUpCard()]);
    await sell(tester, phone);
    await waitFor(tester, find.text('تعذّرت قراءة البطاقة'));
    await tester.tap(find.text('إعادة المحاولة'));
    await waitFor(tester, find.text('من البطاقة الوطنية'));
    expect((camera.photos, phone.waits), (1, 4));
  });

  testWidgets('a reading can be cancelled and started again', (tester) async {
    final phone = MadeUpPhone([], waitsForever: true);
    await sell(tester, phone);
    await waitFor(tester, find.text('جارٍ قراءة البطاقة…'));
    await tester.tap(find.text('إلغاء'));
    await waitFor(tester, find.text('فتح الكاميرا'));
    expect(phone.endings, isNotEmpty);
  });

  testWidgets('without NFC the dealer types the data', (tester) async {
    await sell(tester, MadeUpPhone([], nfc: NfcAvailability.notSupported));
    await waitFor(tester, find.text('أدخل بيانات المشتري كما في البطاقة'));
    expect(find.widgetWithText(TextFormField, 'الاسم الثلاثي *'), findsOneWidget);
  });

  testWidgets('a card that the phone does not find gets a hint about its place', (tester) async {
    await sell(tester, MadeUpPhone([], waitsForever: true));
    await waitFor(tester, find.text('أبقِ البطاقة ثابتة على ظهر الهاتف.'));
    await tester.pump(const Duration(seconds: 8));
    expect(find.text('لم يجد الهاتف البطاقة بعد. حرّكها ببطء من أعلى ظهر الهاتف إلى وسطه.'), findsOneWidget);
  });

  testWidgets('NFC is switched on in the settings of the phone, and the reading goes on by itself', (tester) async {
    final phone = MadeUpPhone([MadeUpCard()], nfc: NfcAvailability.disabled);
    await sell(tester, phone);
    await waitFor(tester, find.text('NFC مطفأ في الهاتف'));
    await tester.tap(find.text('فتح إعدادات NFC'));
    expect(asked.last, ('openNfcSettings', null));

    void leaveAndReturn() {
      for (final state in const [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused,
        AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
    }

    leaveAndReturn();
    await tester.pumpAndSettle();
    expect(find.text('NFC مطفأ في الهاتف'), findsOneWidget);

    phone.nfc = NfcAvailability.available;
    leaveAndReturn();
    await waitFor(tester, find.text('من البطاقة الوطنية'));
    expect(camera.photos, 1);
  });

  testWidgets('the screen stays on from the camera to the end of the reading', (tester) async {
    await sell(tester, MadeUpPhone([MadeUpCard()]));
    await waitFor(tester, find.text('من البطاقة الوطنية'));
    expect(asked, [('keepScreenOn', true), ('keepScreenOn', false)]);
  });

  testWidgets('NFC that is switched off does not stop the sale', (tester) async {
    await sell(tester, MadeUpPhone([], nfc: NfcAvailability.disabled));
    await waitFor(tester, find.text('NFC مطفأ في الهاتف'));
    await tester.tap(find.text('إدخال البيانات يدوياً'));
    await tester.pumpAndSettle();
    expect(find.text('أدخل بيانات المشتري كما في البطاقة'), findsOneWidget);
  });
}
