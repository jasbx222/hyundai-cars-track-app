import '../core/api/json.dart';
import 'car.dart';
import 'enums.dart';

class CarReturn {
  const CarReturn({
    required this.id,
    required this.number,
    required this.status,
    required this.carId,
    required this.chassisNumber,
    required this.model,
    required this.type,
    required this.color,
    required this.invoiceNumber,
    required this.invoiceKind,
    required this.price,
    required this.warehouseName,
    required this.reason,
    required this.photoFileIds,
    required this.requestedAt,
    this.agreedAmount,
    this.branchName,
    this.odometerKm,
    this.damage,
    this.decidedAt,
    this.decisionNotes,
    this.receivedAt,
    this.returnInvoiceNumber,
    this.modelYear,
    this.dealerName,
  });

  factory CarReturn.fromJson(Json json) => CarReturn(
        id: json.str('id'),
        number: json.str('number'),
        status: json.enumeration('status', ReturnStatus.values, ReturnStatus.requested),
        carId: json.str('carId'),
        chassisNumber: json.str('chassisNumber'),
        model: json.str('model'),
        modelYear: json.integerOrNull('modelYear'),
        dealerName: json.strOrNull('dealerName'),
        type: json.str('type'),
        color: json.str('color'),
        invoiceNumber: json.str('invoiceNumber'),
        invoiceKind: json.enumeration('invoiceKind', InvoiceKind.values, InvoiceKind.sales),
        price: json.integer('price'),
        agreedAmount: json.integerOrNull('agreedAmount'),
        warehouseName: json.str('warehouseName'),
        branchName: json.strOrNull('branchName'),
        reason: json.str('reason'),
        odometerKm: json.integerOrNull('odometerKm'),
        damage: json.strOrNull('damage'),
        photoFileIds: json.strings('photoFileIds'),
        requestedAt: json.utc('requestedAtUtc'),
        decidedAt: json.utcOrNull('decidedAtUtc'),
        decisionNotes: json.strOrNull('decisionNotes'),
        receivedAt: json.utcOrNull('receivedAtUtc'),
        returnInvoiceNumber: json.strOrNull('returnInvoiceNumber'),
      );

  final String id;
  final String number;
  final ReturnStatus status;
  final String carId;
  final String chassisNumber;
  final String model;
  final int? modelYear;
  final String? dealerName;
  final String type;
  final String color;
  final String invoiceNumber;
  final InvoiceKind invoiceKind;
  final int price;
  final int? agreedAmount;
  final String warehouseName;
  final String? branchName;
  final String reason;
  final int? odometerKm;
  final String? damage;
  final List<String> photoFileIds;
  final DateTime requestedAt;
  final DateTime? decidedAt;
  final String? decisionNotes;
  final DateTime? receivedAt;
  final String? returnInvoiceNumber;

  String get title => carTitle(model, modelYear);
}
