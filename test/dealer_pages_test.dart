import 'package:flutter_test/flutter_test.dart';
import 'package:hyundai_track/features/dealer/cars/cars_page.dart';
import 'package:hyundai_track/features/dealer/inventory/inventory_page.dart';

import 'support/app.dart';
import 'support/fake_server.dart';
import 'support/warehouse_data.dart' show page;

void main() {
  late FakeServer server;
  setUp(() => server = FakeServer());

  testWidgets('the cars can be narrowed to a model and a colour', (tester) async {
    server
      ..reply('GET dealer/cars/counts', {'held': 1, 'invoice': 1, 'consignment': 0, 'inTransit': 0, 'sold': 0})
      ..reply('GET dealer/cars/options', {
        'models': ['توسان', 'سنتافي'],
        'colors': ['أبيض', 'أسود'],
      })
      ..reply('GET dealer/cars', page([]));
    await showPage(tester, server, const CarsPage());
    expect(find.text('لا توجد سيارات هنا'), findsOneWidget);

    Future<void> tap(Finder what) async {
      await tester.tap(what);
      await tester.pumpAndSettle();
    }

    await tap(find.bySemanticsLabel('تصفية'));
    await tap(find.text('سنتافي'));
    await tap(find.text('أسود'));
    await tap(find.text('عرض السيارات'));
    final query = server.last('GET dealer/cars').queryParameters;
    expect((query['model'], query['color']), ('سنتافي', 'أسود'));
    expect(find.text('لا توجد نتيجة'), findsOneWidget);

    await tap(find.bySemanticsLabel('تصفية'));
    await tap(find.text('إلغاء التصفية'));
    expect(server.last('GET dealer/cars').queryParameters['model'], isNull);
  });

  group('the inventory page', () {
    Map<String, Object?> request(String id, String status) => {
          'id': id,
          'number': 'STK-$id',
          'deadline': '2026-12-31',
          'isLate': false,
          'status': status,
          'requestedAtUtc': '2026-12-28T10:00:00Z',
          'progress': {'total': 1, 'pending': 1, 'submitted': 0, 'approved': 0, 'rejected': 0},
        };

    setUp(() => server.reply('GET dealer/inventory-requests/1', {
          'request': request('1', 'Open'),
          'items': [
            {'id': 'i1', 'carId': 'c1', 'chassisNumber': 'KMHKM81AFRU220914', 'model': 'أيونك 5', 'modelYear': 2026, 'color': 'رمادي', 'status': 'Pending'},
          ],
        }));

    testWidgets('opens the only request that is waiting', (tester) async {
      server.reply('GET dealer/inventory-requests', page([request('1', 'Open'), request('2', 'Completed')]));
      await showPage(tester, server, const InventoryPage());
      expect(find.textContaining('أيونك 5'), findsWidgets);
      expect(find.text('طلبات الجرد السابقة'), findsOneWidget);
    });

    testWidgets('lists the requests when several are waiting', (tester) async {
      server.reply('GET dealer/inventory-requests', page([request('1', 'Open'), request('2', 'Open')]));
      await showPage(tester, server, const InventoryPage());
      expect(find.byType(ProgressCard), findsNWidgets(2));
      expect(find.textContaining('أيونك 5'), findsNothing);
    });
  });
}
