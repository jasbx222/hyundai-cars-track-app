import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:eid_nfc/eid_nfc.dart' show NfcAvailability;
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

  setUp(() {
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

  /// Lets the camera, the reading of the picture and the chip do their real work until [shown] appears.
  Future<void> waitFor(WidgetTester tester, Finder shown) async {
    for (var i = 0; i < 100 && shown.evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(shown, findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  }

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

  testWidgets('NFC that is switched off is asked for, and typing stays possible', (tester) async {
    await sell(tester, MadeUpPhone([], nfc: NfcAvailability.disabled));
    await waitFor(tester, find.text('NFC مطفأ في الهاتف'));
    await tester.tap(find.text('إدخال البيانات يدوياً'));
    await tester.pumpAndSettle();
    expect(find.text('أدخل بيانات المشتري كما في البطاقة'), findsOneWidget);
  });
}
