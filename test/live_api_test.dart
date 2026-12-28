@Tags(['live'])
library;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyundai_track/core/api/api_client.dart';
import 'package:hyundai_track/core/files/files_api.dart';
import 'package:hyundai_track/features/auth/auth_api.dart';
import 'package:hyundai_track/features/dealer/dealer_api.dart';
import 'package:hyundai_track/features/documents/documents_api.dart';
import 'package:hyundai_track/features/notifications/notifications_api.dart';
import 'package:hyundai_track/features/places/places_api.dart';
import 'package:hyundai_track/features/warehouse/warehouse_api.dart';
import 'package:hyundai_track/models/enums.dart';
import 'package:hyundai_track/models/session.dart';

import 'support/fake_server.dart';

const _url = String.fromEnvironment('LIVE_API');
const _password = String.fromEnvironment('LIVE_PASSWORD');

/// Reads every page of both parts from a real server with demo data. Skipped unless LIVE_API is given:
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
    final places = PlacesApi(client);
    final warehouses = await places.warehouses();
    expect(warehouses, isNotEmpty);
    await places.branches(warehouses.first.id);
    final notifications = NotificationsApi(client);
    await notifications.list();
    await notifications.unreadCount();
    await auth.logout();
  }, skip: _url.isEmpty ? 'needs LIVE_API' : false);

  test('the warehouse pages can be read from a real server', () async {
    final client = ApiClient(Dio(BaseOptions(baseUrl: _url)), MemoryStore());
    final auth = AuthApi(client);
    final warehouse = WarehouseApi(client);
    final files = FilesApi(client);
    final me = await auth.login(AccountType.warehouse, 'keeper', _password);
    expect(me.warehouseId, isNotNull);

    final home = await warehouse.home();
    expect(home.warehouseName, me.warehouseName);
    expect((await warehouse.stock()).totalCount, home.carsInStock);
    expect((await warehouse.carCounts())[CarStatus.inWarehouse], home.carsInStock);
    expect((await warehouse.dealers()).items, isNotEmpty);
    await warehouse.carriers();
    await PlacesApi(client).branches(me.warehouseId!);
    for (final car in (await warehouse.cars()).items) {
      final details = await warehouse.car(car.id);
      expect(details.car.chassisNumber, car.chassisNumber);
      expect((await warehouse.cars(search: car.chassisNumber.substring(car.chassisNumber.length - 7))).items.map((found) => found.id), contains(car.id));
      for (final photo in details.photos) {
        expect(await files.bytes(photo.fileId), isNotEmpty);
      }
    }
    final shipments = (await warehouse.shipments()).items;
    for (final shipment in shipments) {
      expect((await warehouse.shipment(shipment.id)).cars, hasLength(shipment.cars.length));
    }
    if (shipments.where((shipment) => shipment.documentId != null).firstOrNull case final shipment?) {
      final documents = DocumentsApi(client, AccountType.warehouse);
      await documents.read(shipment.documentId!);
      expect(String.fromCharCodes((await documents.pdf(shipment.documentId!)).take(4)), '%PDF');
    }
    for (final trip in (await warehouse.trips()).items) {
      expect(trip.to, isNotEmpty);
    }
    for (final item in (await warehouse.returns()).items) {
      await warehouse.carReturn(item.id);
    }
    await NotificationsApi(client).list();
    await auth.logout();
  }, skip: _url.isEmpty ? 'needs LIVE_API' : false);
}
