@Tags(['live'])
library;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyundai_track/core/api/api_client.dart';
import 'package:hyundai_track/features/auth/auth_api.dart';
import 'package:hyundai_track/features/dealer/dealer_api.dart';
import 'package:hyundai_track/features/notifications/notifications_api.dart';
import 'package:hyundai_track/models/session.dart';

import 'support/fake_server.dart';

const _url = String.fromEnvironment('LIVE_API');
const _password = String.fromEnvironment('LIVE_PASSWORD');

/// Reads every page of the dealer part from a real server with demo data. Skipped unless LIVE_API is given:
/// flutter test test/live_api_test.dart --dart-define=LIVE_API=http://localhost:5104 --dart-define=LIVE_PASSWORD=…
void main() {
  test('the dealer pages can be read from a real server', () async {
    final client = ApiClient(Dio(BaseOptions(baseUrl: _url)), MemoryStore());
    final auth = AuthApi(client);
    final dealer = DealerApi(client);
    final me = await auth.login(AccountType.dealer, '1001', _password);
    expect(me.dealerNumber, '1001');

    final home = await dealer.home();
    expect(home.dealerNumber, '1001');
    for (final tab in CarTab.values) {
      for (final car in (await dealer.cars(tab)).items) {
        expect((await dealer.car(car.id)).car.chassisNumber, car.chassisNumber);
      }
    }
    for (final shipment in (await dealer.shipments()).items) {
      await dealer.shipment(shipment.id);
    }
    for (final sale in (await dealer.sales()).items) {
      await dealer.sale(sale.id);
    }
    for (final item in (await dealer.returns()).items) {
      await dealer.carReturn(item.id);
    }
    for (final request in (await dealer.inventoryRequests()).items) {
      await dealer.inventoryRequest(request.id);
    }
    for (final invoice in (await dealer.invoices()).items) {
      expect((await dealer.invoice(invoice.id)).lines, hasLength(invoice.carCount));
    }
    await dealer.offers();
    final statement = await dealer.statement();
    expect(statement.current.amount, home.balance.amount);
    expect(String.fromCharCodes((await dealer.statementPdf()).take(4)), '%PDF');
    final warehouses = await dealer.warehouses();
    expect(warehouses, isNotEmpty);
    await dealer.branches(warehouses.first.id);
    final notifications = NotificationsApi(client);
    await notifications.list();
    await notifications.unreadCount();
    await auth.logout();
  }, skip: _url.isEmpty ? 'needs LIVE_API' : false);
}
