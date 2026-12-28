import '../core/api/json.dart';
import '../core/format/format.dart';
import 'car.dart';
import 'enums.dart';

class ShipmentCar {
  const ShipmentCar({
    required this.carId,
    required this.chassisNumber,
    required this.model,
    required this.type,
    required this.color,
    required this.price,
    required this.status,
    this.problem,
    this.problemNotes,
    this.problemAt,
    this.modelYear,
    this.odometerKm,
  });

  factory ShipmentCar.fromJson(Json json) => ShipmentCar(
        carId: json.str('carId'),
        chassisNumber: json.str('chassisNumber'),
        model: json.str('model'),
        modelYear: json.integerOrNull('modelYear'),
        type: json.str('type'),
        color: json.str('color'),
        price: json.integer('price'),
        status: json.enumeration('status', ShipmentLineStatus.values, ShipmentLineStatus.inTransit),
        problem: json.enumOrNull('problem', DeliveryProblem.values),
        problemNotes: json.strOrNull('problemNotes'),
        problemAt: json.utcOrNull('problemAtUtc'),
        odometerKm: json.integerOrNull('odometerKm'),
      );

  final String carId;
  final String chassisNumber;
  final String model;
  final int? modelYear;
  final String type;
  final String color;
  final int price;
  final ShipmentLineStatus status;
  final DeliveryProblem? problem;
  final String? problemNotes;
  final DateTime? problemAt;
  final int? odometerKm;

  String get title => carTitle(model, modelYear);
}

class Shipment {
  const Shipment({
    required this.id,
    required this.number,
    required this.status,
    required this.dealerNumber,
    required this.dealerName,
    required this.warehouseName,
    required this.keeperName,
    required this.invoiceNumber,
    required this.invoiceKind,
    required this.driverName,
    required this.dispatchedAt,
    required this.cars,
    this.dealerPhone,
    this.terms,
    this.carrierName,
    this.truckPlate,
    this.deliveredAt,
    this.documentId,
    this.documentNumber,
  });

  factory Shipment.fromJson(Json json) => Shipment(
        id: json.str('id'),
        number: json.str('number'),
        status: json.enumeration('status', ShipmentStatus.values, ShipmentStatus.inTransit),
        dealerNumber: json.str('dealerNumber'),
        dealerName: json.str('dealerName'),
        dealerPhone: json.strOrNull('dealerPhone'),
        warehouseName: json.str('warehouseName'),
        keeperName: json.str('keeperName'),
        invoiceNumber: json.str('invoiceNumber'),
        invoiceKind: json.enumeration('invoiceKind', InvoiceKind.values, InvoiceKind.sales),
        terms: json.enumOrNull('terms', PaymentTerms.values),
        driverName: json.str('driverName'),
        carrierName: json.strOrNull('carrierName'),
        truckPlate: json.strOrNull('truckPlate'),
        dispatchedAt: json.utc('dispatchedAtUtc'),
        deliveredAt: json.utcOrNull('deliveredAtUtc'),
        documentId: json.strOrNull('documentId'),
        documentNumber: json.strOrNull('documentNumber'),
        cars: json.list('cars', ShipmentCar.fromJson),
      );

  final String id;
  final String number;
  final ShipmentStatus status;
  final String dealerNumber;
  final String dealerName;
  final String? dealerPhone;
  final String warehouseName;
  final String keeperName;
  final String invoiceNumber;
  final InvoiceKind invoiceKind;
  final PaymentTerms? terms;
  final String driverName;
  final String? carrierName;
  final String? truckPlate;
  final DateTime dispatchedAt;
  final DateTime? deliveredAt;
  final String? documentId;
  final String? documentNumber;
  final List<ShipmentCar> cars;

  /// Cars that still wait for the receipt code.
  List<ShipmentCar> get waiting => [...cars.where((car) => car.status == ShipmentLineStatus.inTransit)];

  /// Cars that were not handed over: they go back to a warehouse or to a second try.
  List<ShipmentCar> get stopped =>
      [...cars.where((car) => car.status == ShipmentLineStatus.refused || car.status == ShipmentLineStatus.failed)];

  static String nameOf(List<ShipmentCar> cars) => cars.isEmpty ? '' : withOthers(cars.first.title, cars.length);
}

class DeliveryCode {
  const DeliveryCode(this.code, this.expiresAt, this.isLocked, this.isExpired);

  factory DeliveryCode.fromJson(Json json) =>
      DeliveryCode(json.str('code'), json.utc('expiresAtUtc'), json.flag('isLocked'), json.flag('isExpired'));

  final String code;
  final DateTime expiresAt;

  /// Too many wrong tries by the deliverer.
  final bool isLocked;
  final bool isExpired;

  bool get isUsable => !isLocked && !isExpired;
}
