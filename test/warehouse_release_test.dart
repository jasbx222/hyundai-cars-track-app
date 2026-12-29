import 'dart:typed_data';

import 'package:camera/camera.dart' show XFile;
import 'package:flutter_test/flutter_test.dart';
import 'package:hyundai_track/core/api/api_exception.dart';
import 'package:hyundai_track/core/files/files_api.dart';
import 'package:hyundai_track/features/warehouse/release/driver_field.dart';
import 'package:hyundai_track/features/warehouse/release/release_draft.dart';
import 'package:hyundai_track/features/warehouse/release/release_page.dart';
import 'package:hyundai_track/features/warehouse/warehouse_api.dart';
import 'package:hyundai_track/models/car.dart';
import 'package:hyundai_track/models/enums.dart';
import 'package:hyundai_track/models/warehouse.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app.dart';
import 'support/fake_server.dart';
import 'support/warehouse_data.dart';

void main() {
  late FakeServer server;

  setUp(() => server = FakeServer()
    ..reply('GET warehouse/dealers', page([dealerJson('d1', '1042', 'معرض الرافدين'), dealerJson('d2', '1043', 'معرض النور')]))
    ..reply('GET warehouse/stock', page([carJson('c1', '482913'), carJson('c2', '482914')]))
    ..reply('GET warehouse/carriers', page([
      {
        'id': 'k1',
        'name': 'شركة الطريق',
        'trucks': [
          {'plateNumber': '12345 بغداد', 'driverName': 'حسن علي', 'isActive': true},
        ],
      },
    ]))
    ..reply('GET lookups/branches', <Object>[])
    ..reply('POST files', {'id': 'photo'}, status: 201)
    ..reply('POST warehouse/releases', {'shipmentId': 's1', 'documentId': 'doc1', 'documentNumber': 'TR-0007'}, status: 201));

  group('the draft', () {
    late ReleaseDraft draft;
    late WarehouseApi api;
    late FilesApi files;

    setUp(() {
      final client = clientFor(server, MemoryStore());
      (api, files) = (WarehouseApi(client), FilesApi(client));
      draft = ReleaseDraft()
        ..dealer = const DealerChoice('d1', '1042', 'معرض الرافدين', null)
        ..toggle(Car.fromJson(carJson('c1', '482913')))
        ..toggle(Car.fromJson(carJson('c2', '482914')));
      draft.invoiceNumber.text = ' INV-9 ';
      draft.driverName.text = 'حسن علي';
      draft.cars.first.odometer.text = '1,250';
      draft.cars.first.photos[PhotoKind.front] = XFile.fromData(Uint8List(4), path: 'front.jpg');
      draft.cars.first.photos[PhotoKind.back] = XFile.fromData(Uint8List(4), path: 'back.jpg');
    });

    test('prices start from the wholesale price, and one truck fills the driver', () {
      expect(draft.total, 90000000);
      draft.cars.last.price.text = '44,000,000';
      expect(draft.total, 89000000);
      draft.carrier = const Carrier('k1', 'شركة الطريق', [Truck('12345 بغداد', 'كاظم')]);
      expect((draft.driverName.text, draft.truckPlate.text), ('كاظم', '12345 بغداد'));
      draft.toggle(draft.cars.last.car);
      expect(draft.cars, hasLength(1));
    });

    test('photos go up first, and are not sent twice when the release has to be tried again', () async {
      server.fail('POST warehouse/releases', 409, 'invoice.number_taken', 'رقم الفاتورة مستخدم');
      await expectLater(draft.send(api, files), throwsA(isA<ApiException>()));
      expect((server.countOf('POST files'), draft.release), (2, null));

      server.reply('POST warehouse/releases', {'shipmentId': 's1', 'documentId': 'doc1', 'documentNumber': 'TR-0007'}, status: 201);
      await draft.send(api, files);
      expect(server.countOf('POST files'), 2);
      expect(server.last('POST warehouse/releases').data, {
        'dealerId': 'd1',
        'kind': 'Sales',
        'terms': 'Credit',
        'invoiceNumber': 'INV-9',
        'driverName': 'حسن علي',
        'carrierId': null,
        'truckPlate': null,
        'cars': [
          {'carId': 'c1', 'price': 45000000, 'odometerKm': 1250},
          {'carId': 'c2', 'price': 45000000, 'odometerKm': null},
        ],
      });
    });

    test('photos that were not saved can be sent again without a second release', () async {
      await draft.send(api, files);
      await expectLater(draft.linkPhotos(api), throwsA(isA<ApiException>())); // no handler: the connection is lost
      expect(draft.photosLinked, isFalse);

      server.reply('POST warehouse/cars/c1/photos', null, status: 204);
      await draft.linkPhotos(api);
      expect((draft.photosLinked, server.countOf('POST warehouse/releases')), (true, 1));
      expect(server.last('POST warehouse/cars/c1/photos').data, {
        'photos': [
          {'fileId': 'photo', 'kind': 'Front'},
          {'fileId': 'photo', 'kind': 'Back'},
        ],
        'branchId': null,
        'shipmentId': 's1',
      });
    });
  });

  testWidgets('a release goes from the dealer to the result', (tester) async {
    Future<void> tap(Finder what) async {
      await tester.ensureVisible(what);
      await tester.tap(what);
      await tester.pumpAndSettle();
    }

    await showPage(tester, server, const ReleasePage(), role: 'WarehouseKeeper');
    await tap(find.text('التالي')); // nothing is picked yet
    expect(find.text('الخطوة 1 من 3 · التاجر'), findsOneWidget);
    await tap(find.text('معرض الرافدين'));
    await tap(find.text('التالي'));
    await tap(find.textContaining('482913'));
    await tap(find.text('التالي (سيارة واحدة)'));

    await tap(find.text('التالي — صور السيارات'));
    expect(find.text('اكتب رقم الفاتورة'), findsOneWidget);
    expect(find.text('اختر شركة النقل'), findsOneWidget);
    expect(find.text('45,000,000 د.ع'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'رقم الفاتورة'), 'INV-9');
    await tap(find.widgetWithText(TextFormField, 'شركة النقل *'));
    await tap(find.text('شركة الطريق'));
    await tap(find.text('التالي — صور السيارات'));

    expect(find.text('صور السيارة'), findsOneWidget);
    await tester.tap(find.text('إخراج السيارة'));
    // Not pumpAndSettle: the button keeps turning while the question is open.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('صور ناقصة'), findsOneWidget);
    await tap(find.text('المتابعة بدونها'));
    expect(find.text('السيارة في الطريق'), findsOneWidget);
    expect(find.text('TR-0007'), findsOneWidget);
    expect((server.last('POST warehouse/releases').data as Map)['driverName'], 'حسن علي');
  });

  testWidgets('the driver is picked from the trucks of the carrier, or typed', (tester) async {
    final draft = ReleaseDraft()
      ..carrier = const Carrier('k1', 'شركة الطريق', [
        Truck('111 بغداد', 'حسن علي'),
        Truck('222 بغداد', null),
      ]);
    final form = GlobalKey<FormState>();
    await showPage(tester, server, Scaffold(body: Form(key: form, child: DriverField(draft))));
    Future<void> tap(Finder what) async {
      await tester.tap(what);
      await tester.pumpAndSettle();
    }

    expect(form.currentState!.validate(), isFalse);
    await tap(find.byType(DriverField));
    await tap(find.text('حسن علي'));
    expect(find.text('حسن علي · 111 بغداد'), findsOneWidget); // the sheet is closed

    await tap(find.byType(DriverField));
    await tap(find.text('شاحنة 222 بغداد'));
    await tap(find.text('تم')); // the driver of the other truck does not stay
    expect(find.text('اكتب اسم السائق'), findsWidgets);
    await tester.enterText(find.widgetWithText(TextFormField, 'اسم السائق *'), 'عباس كريم');
    await tap(find.text('تم'));
    expect((draft.driverName.text, draft.truckPlate.text), ('عباس كريم', '222 بغداد'));
    expect(form.currentState!.validate(), isTrue);
  });

  testWidgets('the back button goes one step back and keeps what was picked', (tester) async {
    await showPage(tester, server, const ReleasePage(), role: 'WarehouseKeeper');
    await tester.tap(find.text('معرض النور'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('الخطوة 1 من 3 · التاجر'), findsOneWidget);
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    expect(find.text('الخطوة 2 من 3 · السيارات'), findsOneWidget);
  });
}
