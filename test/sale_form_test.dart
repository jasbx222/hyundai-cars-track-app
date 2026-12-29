import 'dart:typed_data';

import 'package:camera/camera.dart' show XFile;
import 'package:flutter_test/flutter_test.dart';
import 'package:hyundai_track/core/device/id_card/id_card_reader.dart';
import 'package:hyundai_track/features/dealer/sales/sale_form.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app.dart';
import 'support/fake_server.dart';

void main() {
  late FakeServer server;
  late List<String> saved;

  setUp(() {
    server = FakeServer()..reply('POST files', {'id': 'photo-1'}, status: 201);
    saved = [];
  });

  Future<void> show(WidgetTester tester, {IdCard? card, bool withPhoto = true}) => showPage(
      tester,
      server,
      SaleForm(
        carId: 'car-1',
        title: 'توسان 2026',
        chassis: 'KMHJB81BPRU482913',
        onConsignment: false,
        card: card,
        back: withPhoto ? XFile.fromData(Uint8List(10), path: 'back.jpg') : null,
        onSaved: saved.add,
      ));

  Finder field(String label) => find.widgetWithText(TextFormField, label);
  Future<void> send(WidgetTester tester) async {
    await tester.runAsync(() async {
      await tester.tap(find.text('إرسال للمبيعات'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
  }

  Future<void> fill(WidgetTester tester) async {
    await tester.enterText(field('رقم الهاتف *'), '٠٧٧٠١٢٣٤٥٦٧');
    await tester.enterText(field('عنوان السكن *'), 'بغداد');
    await tester.enterText(field('سعر البيع للمشتري (د.ع) *'), '٥٨٠٠٠٠٠٠');
  }

  testWidgets('nothing is sent while something is missing', (tester) async {
    await show(tester, withPhoto: false);
    await send(tester);
    expect(find.text('صوّر ظهر الهوية'), findsOneWidget);
    expect(find.text('اكتب الاسم الثلاثي كاملاً'), findsOneWidget);
    expect(server.requests.where((request) => request.method == 'POST'), isEmpty);
  });

  testWidgets('a refused sale can be sent again without sending the photo again', (tester) async {
    await show(tester);
    await tester.enterText(field('الاسم الثلاثي *'), 'علي حسن كاظم');
    await tester.enterText(field('رقم البطاقة الوطنية *'), '1990 1234 5678');
    await fill(tester);

    server.fail('POST dealer/sales', 409, 'sale.car_not_available', 'السيارة ليست عندك');
    await send(tester);
    expect(find.text('السيارة ليست عندك'), findsOneWidget);
    expect(saved, isEmpty);

    server.reply('POST dealer/sales', {'id': 'sale-1'}, status: 201);
    await send(tester);
    expect(saved, ['sale-1']);
    expect(server.countOf('POST files'), 1);
    expect(server.last('POST dealer/sales').data, {
      'carId': 'car-1',
      'buyerName': 'علي حسن كاظم',
      'nationalId': '199012345678',
      'phone': '07701234567',
      'address': 'بغداد',
      'idFrontFileId': null,
      'idBackFileId': 'photo-1',
      'clientReportedNfc': false,
      'salePrice': 58000000,
      'offerIds': <String>[],
    });
  });

  testWidgets('a failed upload shows the message of the server', (tester) async {
    await show(tester, card: const IdCard(fullName: 'علي حسن كاظم', nationalId: '199012345678'));
    await fill(tester);
    server.fail('POST files', 400, 'file.type_not_allowed', 'نوع الملف غير مسموح');
    await send(tester);
    expect(find.text('نوع الملف غير مسموح'), findsOneWidget);
    expect(server.countOf('POST dealer/sales'), 0);
  });

  testWidgets('what the card says is locked and reported', (tester) async {
    await show(tester, card: const IdCard(fullName: 'علي حسن كاظم', nationalId: '199012345678'));
    final name = tester.widget<EditableText>(find.descendant(of: field('الاسم الثلاثي'), matching: find.byType(EditableText)));
    expect(name.readOnly, isTrue);
    await fill(tester);
    server.reply('POST dealer/sales', {'id': 'sale-1'}, status: 201);
    await send(tester);
    expect((server.last('POST dealer/sales').data as Map)['clientReportedNfc'], isTrue);
  });
}
