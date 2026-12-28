import '../../core/api/api_client.dart';
import '../../core/api/json.dart';
import '../../core/api/paged.dart';
import '../../models/car.dart';
import '../../models/car_return.dart';
import '../../models/enums.dart';
import '../../models/shipment.dart';
import '../../models/warehouse.dart';

typedef KindOfPhoto = ({String fileId, PhotoKind kind});

class ReleaseInput {
  const ReleaseInput({
    required this.dealerId,
    required this.kind,
    required this.terms,
    required this.invoiceNumber,
    required this.driverName,
    required this.cars,
    this.carrierId,
    this.truckPlate,
  });

  final String dealerId;
  final InvoiceKind kind;
  final PaymentTerms terms;
  final String invoiceNumber;
  final String driverName;
  final String? carrierId;
  final String? truckPlate;
  final List<({String carId, int price, int? odometerKm})> cars;

  Json toJson() => {
        'dealerId': dealerId,
        'kind': kind.apiName,
        'terms': terms.apiName,
        'invoiceNumber': invoiceNumber,
        'driverName': driverName,
        'carrierId': carrierId,
        'truckPlate': truckPlate,
        'cars': [
          for (final car in cars) {'carId': car.carId, 'price': car.price, 'odometerKm': car.odometerKm},
        ],
      };
}

/// Every call of the warehouse part. No call sends the keeper's warehouse: the server takes it from the signed-in account.
class WarehouseApi {
  const WarehouseApi(this._client);

  final ApiClient _client;

  Future<WarehouseHome> home() async => WarehouseHome.fromJson(await _client.get('warehouse/home'));
  Future<Paged<Trip>> trips({int page = 1}) => _client.getPage('warehouse/trips', Trip.fromJson, page: page);

  /// [search] is a dealer's number or name.
  Future<Paged<DealerChoice>> dealers({String? search, int page = 1}) =>
      _client.getPage('warehouse/dealers', DealerChoice.fromJson, page: page, query: {'search': _text(search)});
  Future<List<Carrier>> carriers() async => (await _client.getPage('warehouse/carriers', Carrier.fromJson, pageSize: 100)).items;

  /// Cars that can be released now. [search] is a chassis number or its last 7 characters.
  Future<Paged<Car>> stock({String? search, int page = 1}) =>
      _client.getPage('warehouse/stock', Car.fromJson, page: page, query: {'search': _text(search)});

  /// All cars of the warehouse, or those of one [status].
  Future<Paged<Car>> cars({CarStatus? status, String? search, int page = 1}) =>
      _client.getPage('cars', Car.fromJson, page: page, query: {'status': status?.apiName, 'search': _text(search)});
  Future<CarCounts> carCounts() async => CarCounts.fromJson(await _client.get('cars/status-counts'));
  Future<CarDetails> car(String id) async => CarDetails.fromJson(await _client.get('cars/$id'));
  Future<void> addPhotos(String carId, List<KindOfPhoto> photos, {String? branchId, String? shipmentId}) =>
      _client.post('warehouse/cars/$carId/photos', {'photos': _photos(photos), 'branchId': branchId, 'shipmentId': shipmentId});

  Future<Paged<Shipment>> shipments({ShipmentStatus? status, String? search, int page = 1, int pageSize = 20}) =>
      _client.getPage('warehouse/releases', Shipment.fromJson,
          page: page, pageSize: pageSize, query: {'status': status?.apiName, 'search': _text(search)});
  Future<Shipment> shipment(String id) async => Shipment.fromJson(await _client.get('warehouse/releases/$id'));
  Future<Release> release(ReleaseInput input) async => Release.fromJson((await _client.post('warehouse/releases', input.toJson()))!);
  Future<void> confirmDelivery(String shipmentId, String code) => _client.post('warehouse/releases/$shipmentId/confirm-delivery', {'code': code});
  Future<void> reportProblem(String shipmentId,
          {required List<String> carIds, required DeliveryProblem problem, required List<String> photoFileIds, String? notes}) =>
      _client.post('warehouse/releases/$shipmentId/fail',
          {'carIds': carIds, 'problem': problem.apiName, 'notes': _text(notes), 'photoFileIds': photoFileIds});
  Future<void> retry(String shipmentId, List<String> carIds) => _client.post('warehouse/releases/$shipmentId/retry', {'carIds': carIds});
  Future<void> bringBack(String shipmentId, {required List<String> carIds, required String warehouseId, String? branchId, String? notes}) =>
      _client.post('warehouse/releases/$shipmentId/return-to-warehouse',
          {'carIds': carIds, 'warehouseId': warehouseId, 'branchId': branchId, 'notes': _text(notes)});

  Future<Paged<CarReturn>> returns({ReturnStatus? status, int page = 1}) =>
      _client.getPage('warehouse/returns', CarReturn.fromJson, page: page, query: {'status': status?.apiName});
  Future<CarReturn> carReturn(String id) async => CarReturn.fromJson(await _client.get('returns/$id'));
  Future<void> receiveReturn(String id, {required int odometerKm, String? damage, List<KindOfPhoto> photos = const []}) =>
      _client.post('warehouse/returns/$id/receive', {'odometerKm': odometerKm, 'damage': _text(damage), 'photos': _photos(photos)});

  static List<Json> _photos(List<KindOfPhoto> photos) => [for (final photo in photos) {'fileId': photo.fileId, 'kind': photo.kind.apiName}];
  static String? _text(String? value) => value == null || value.trim().isEmpty ? null : value.trim();
}
