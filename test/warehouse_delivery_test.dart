import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hyundai_track/core/media/scan_page.dart';
import 'package:hyundai_track/core/widgets/code_boxes.dart';
import 'package:hyundai_track/features/warehouse/delivery/deliver_page.dart';
import 'package:hyundai_track/features/warehouse/delivery/fail_page.dart';
import 'package:hyundai_track/features/warehouse/delivery/stopped_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app.dart';
import 'support/fake_server.dart';
import 'support/warehouse_data.dart';

void main() {
  late FakeServer server;
  const confirm = 'POST warehouse/releases/s1/confirm-delivery';

  setUp(() => server = FakeServer()..reply('GET warehouse/releases/s1', shipmentJson()));

  Future<void> type(WidgetTester tester, String code) async {
    for (final digit in code.split('')) {
      await tester.tap(find.bySemanticsLabel(digit).last);
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  String shown(WidgetTester tester) => tester.widget<CodeBoxes>(find.byType(CodeBoxes)).code;

  testWidgets('the sixth digit sends the code, and the right one hands the car over', (tester) async {
    server.reply(confirm, null, status: 204);
    await showPage(tester, server, const DeliverPage('s1'));
    await type(tester, '12345');
    expect(server.countOf(confirm), 0);
    await type(tester, '6');
    expect(server.last(confirm).data, {'code': '123456'});
    expect(find.text('تم تسليم السيارة'), findsOneWidget);
    expect(find.textContaining('استلمها معرض الرافدين'), findsOneWidget);
  });

  testWidgets('a wrong code says so, and the next key starts a new code', (tester) async {
    server.fail(confirm, 422, 'shipment.wrong_code', 'رمز الاستلام غير صحيح');
    await showPage(tester, server, const DeliverPage('s1'));
    await type(tester, '111111');
    expect(find.text('رمز الاستلام غير صحيح'), findsOneWidget);
    expect(find.text('تم تسليم السيارة'), findsNothing);
    await type(tester, '2');
    expect((shown(tester), find.text('رمز الاستلام غير صحيح').evaluate().length), ('2', 0));
    await tester.tap(find.bySemanticsLabel('مسح'));
    await tester.pumpAndSettle();
    expect(shown(tester), '');
  });

  testWidgets('without a connection the car is not handed over', (tester) async {
    server.on(confirm, (_) => throw TimeoutException('offline'));
    await showPage(tester, server, const DeliverPage('s1'));
    await type(tester, '123456');
    expect(find.text('لا يوجد اتصال بالإنترنت'), findsOneWidget);
    expect(find.textContaining('لا تسلّم السيارة قبل قبوله'), findsOneWidget);

    server.reply(confirm, null, status: 204);
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('تم تسليم السيارة'), findsOneWidget);
  });

  testWidgets('a code that was accepted although its answer got lost counts as delivered', (tester) async {
    server.fail(confirm, 422, 'shipment.not_awaiting_code', 'لا توجد سيارات بانتظار رمز الاستلام في هذه الرحلة');
    await showPage(tester, server, const DeliverPage('s1'));
    server.reply('GET warehouse/releases/s1', shipmentJson(lines: ['Delivered'], status: 'Completed', deliveredAt: '2026-12-20T12:00:00Z'));
    await type(tester, '123456');
    expect(find.text('تم تسليم السيارة'), findsOneWidget);
  });

  testWidgets('a report needs a reason and a photo', (tester) async {
    await showPage(tester, server, const FailPage('s1'));
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    expect(find.text('توثيق الحالة'), findsNothing);
    await tester.tap(find.text('التاجر غير موجود'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    expect(find.text('السبب: التاجر غير موجود'), findsOneWidget);
    await tester.tap(find.text('إرسال البلاغ'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('صوّر السيارة أولاً، الصورة مطلوبة'), findsOneWidget);
    expect(server.requests.where((request) => request.method == 'POST'), isEmpty);
  });

  testWidgets('cars that were not handed over can go back one by one', (tester) async {
    server
      ..reply('GET warehouse/releases/s1', shipmentJson(lines: ['Failed', 'Failed', 'Delivered'], status: 'NeedsAction'))
      ..reply('GET lookups/branches', [
        {'id': 'b1', 'name': 'الساحة الأولى'},
      ])
      ..reply('POST warehouse/releases/s1/return-to-warehouse', null, status: 204);
    await showPage(tester, server, const StoppedPage('s1'), role: 'WarehouseKeeper');
    await tester.tap(find.textContaining('482914'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إرجاع السيارة إلى المخزن'));
    await tester.pumpAndSettle();
    expect(find.text('لا يُسجَّل أي مبلغ على التاجر'), findsOneWidget);
    expect(find.text('مخزن تجريبي'), findsOneWidget);

    await tester.tap(find.text('تأكيد وصولها إلى المخزن'));
    await tester.pumpAndSettle();
    expect(find.text('اختر الفرع'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextFormField, 'الفرع *'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الساحة الأولى'));
    await tester.pumpAndSettle();
    server.reply('GET warehouse/releases/s1', shipmentJson(lines: ['Returned', 'Failed', 'Delivered'], status: 'NeedsAction'));
    await tester.tap(find.text('تأكيد وصولها إلى المخزن'));
    await tester.pumpAndSettle();
    expect(server.last('POST warehouse/releases/s1/return-to-warehouse').data, {
      'carIds': ['c1'],
      'warehouseId': 'w1',
      'branchId': 'b1',
      'notes': null,
    });
    expect(find.text('لم يتم التسليم'), findsOneWidget); // the second car still waits for a decision
  });

  test('a chassis number is found inside what the camera reads', () {
    expect(chassisIn('KMHJB81BPRU482913'), 'KMHJB81BPRU482913');
    expect(chassisIn('IKMHJB81BPRU482913'), 'KMHJB81BPRU482913');
    expect(chassisIn('kmhjb81bpru482913\r\n'), 'KMHJB81BPRU482913');
    expect(chassisIn('https://example.com'), isNull);
    expect(chassisIn(null), isNull);
  });
}
