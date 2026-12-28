import 'dart:typed_data';

import '../../core/api/api_client.dart';
import '../../core/api/json.dart';
import '../../core/api/paged.dart';
import '../../models/car.dart';
import '../../models/dealer.dart';
import '../../models/enums.dart';
import '../../models/money.dart';
import '../../models/shipment.dart';

enum CarTab { held, invoice, consignment, inTransit, sold }

enum InvoiceView { open, dueSoon, overdue }

class SaleInput {
  const SaleInput({
    required this.carId,
    required this.buyerName,
    required this.nationalId,
    required this.phone,
    required this.address,
    required this.clientReportedNfc,
    this.idFrontFileId,
    this.idBackFileId,
    this.salePrice,
    this.offerIds = const [],
  });

  final String carId;
  final String buyerName;
  final String nationalId;
  final String phone;
  final String address;
  final bool clientReportedNfc;
  final String? idFrontFileId;
  final String? idBackFileId;
  final int? salePrice;
  final List<String> offerIds;

  Json toJson() => {
        'carId': carId,
        'buyerName': buyerName,
        'nationalId': nationalId,
        'phone': phone,
        'address': address,
        'idFrontFileId': idFrontFileId,
        'idBackFileId': idBackFileId,
        'clientReportedNfc': clientReportedNfc,
        'salePrice': salePrice,
        'offerIds': offerIds,
      };
}

class ReturnInput {
  const ReturnInput({required this.carId, required this.warehouseId, required this.reason, required this.photoFileIds, this.branchId, this.odometerKm, this.damage});

  final String carId;
  final String warehouseId;
  final String? branchId;
  final String reason;
  final int? odometerKm;
  final String? damage;
  final List<String> photoFileIds;

  Json toJson() => {
        'carId': carId,
        'warehouseId': warehouseId,
        'branchId': branchId,
        'reason': reason,
        'odometerKm': odometerKm,
        'damage': damage,
        'photoFileIds': photoFileIds,
      };
}

class VideoInput {
  const VideoInput({required this.code, required this.fileId, required this.capturedAt, required this.latitude, required this.longitude, this.seconds});

  final String code;
  final String fileId;
  final DateTime capturedAt;
  final double latitude;
  final double longitude;
  final int? seconds;

  Json toJson() => {
        'code': code,
        'videoFileId': fileId,
        'capturedAtUtc': capturedAt.toUtc().toIso8601String(),
        'latitude': latitude,
        'longitude': longitude,
        'durationSeconds': seconds,
      };
}

/// Every call of the dealer part. No call sends a dealer id: the server takes the dealer from the signed-in account.
class DealerApi {
  const DealerApi(this._client);

  final ApiClient _client;

  Future<DealerHome> home() async => DealerHome.fromJson(await _client.get('dealer/home'));

  Future<Paged<DealerCar>> cars(CarTab tab, {int page = 1, int pageSize = 10, String? search}) => _client.getPage('dealer/cars', DealerCar.fromJson,
      page: page, pageSize: pageSize, query: {'tab': tab.apiName, 'search': _text(search)});
  Future<DealerCarCounts> carCounts() async => DealerCarCounts.fromJson(await _client.get('dealer/cars/counts'));
  Future<CarDetails> car(String id) async => CarDetails.fromJson(await _client.get('dealer/cars/$id'));

  Future<Paged<Shipment>> shipments({ShipmentStatus? status, int page = 1}) =>
      _client.getPage('dealer/shipments', Shipment.fromJson, page: page, query: {'status': status?.apiName});
  Future<Shipment> shipment(String id) async => Shipment.fromJson(await _client.get('dealer/shipments/$id'));
  Future<DeliveryCode> code(String shipmentId) async => DeliveryCode.fromJson(await _client.get('dealer/shipments/$shipmentId/code'));
  Future<DeliveryCode> newCode(String shipmentId) async =>
      DeliveryCode.fromJson((await _client.post('dealer/shipments/$shipmentId/code/regenerate'))!);
  Future<void> refuse(String shipmentId, {required List<String> carIds, required DeliveryProblem problem, required List<String> photoFileIds, String? notes}) =>
      _client.post('dealer/shipments/$shipmentId/refuse',
          {'carIds': carIds, 'problem': problem.apiName, 'notes': _text(notes), 'photoFileIds': photoFileIds});

  Future<List<Offer>> offers() async => (await _client.getPage('dealer/offers', Offer.fromJson, pageSize: 100)).items;

  /// [search] is a sale number, a chassis number, or the buyer's name or phone.
  Future<Paged<Sale>> sales({SaleStatus? status, String? search, int page = 1}) =>
      _client.getPage('dealer/sales', Sale.fromJson, page: page, query: {'status': status?.apiName, 'search': _text(search)});
  Future<Sale> sale(String id) async => Sale.fromJson(await _client.get('dealer/sales/$id'));
  Future<String> submitSale(SaleInput input) async => (await _client.post('dealer/sales', input.toJson()))!.str('id');
  Future<void> correctSale(String id, SaleInput input) => _client.put('dealer/sales/$id', input.toJson());
  Future<void> cancelSale(String id) => _client.post('dealer/sales/$id/cancel');

  Future<Paged<CarReturn>> returns({ReturnStatus? status, int page = 1}) =>
      _client.getPage('dealer/returns', CarReturn.fromJson, page: page, query: {'status': status?.apiName});
  Future<CarReturn> carReturn(String id) async => CarReturn.fromJson(await _client.get('dealer/returns/$id'));
  Future<String> requestReturn(ReturnInput input) async => (await _client.post('dealer/returns', input.toJson()))!.str('id');
  Future<void> cancelReturn(String id) => _client.post('dealer/returns/$id/cancel');
  Future<List<Place>> warehouses() async => _places(await _client.getList('lookups/warehouses'));
  Future<List<Place>> branches(String warehouseId) async => _places(await _client.getList('lookups/branches', {'warehouseId': warehouseId}));

  Future<Paged<InventoryRequest>> inventoryRequests({int page = 1}) =>
      _client.getPage('dealer/inventory-requests', InventoryRequest.fromJson, page: page);
  Future<InventoryDetails> inventoryRequest(String id) async => InventoryDetails.fromJson(await _client.get('dealer/inventory-requests/$id'));
  Future<ChallengeCode> challenge(String requestId, String itemId) async =>
      ChallengeCode.fromJson((await _client.post('dealer/inventory-requests/$requestId/items/$itemId/challenge'))!);
  Future<void> submitVideo(String requestId, String itemId, VideoInput input) =>
      _client.post('dealer/inventory-requests/$requestId/items/$itemId/video', input.toJson());

  Future<Statement> statement() async => Statement.fromJson(await _client.get('dealer/statement'));
  Future<Uint8List> statementPdf() async => Uint8List.fromList(await _client.download('dealer/statement', {'format': 'pdf'}));
  Future<Paged<Invoice>> invoices({InvoiceView? view, int page = 1}) =>
      _client.getPage('dealer/invoices', Invoice.fromJson, page: page, query: {'view': view?.apiName});
  Future<InvoiceDetails> invoice(String id) async => InvoiceDetails.fromJson(await _client.get('dealer/invoices/$id'));

  Future<TransferDocument> document(String id) async => TransferDocument.fromJson(await _client.get('dealer/documents/$id'));
  Future<Uint8List> documentPdf(String id) async => Uint8List.fromList(await _client.download('dealer/documents/$id', {'format': 'pdf'}));
  Future<void> sign(String documentId, SigningParty party, String signerName, {String? signatureFileId}) =>
      _client.post('dealer/documents/$documentId/signatures',
          {'party': party.apiName, 'signerName': signerName, 'signatureFileId': signatureFileId});

  static String? _text(String? value) => value == null || value.trim().isEmpty ? null : value.trim();
  static List<Place> _places(List<dynamic> items) => [for (final item in items) Place.fromJson(item as Json)];
}
