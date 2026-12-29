import '../core/api/json.dart';
import 'car.dart';
import 'enums.dart';
import 'money.dart';
import 'shipment.dart';

class LastPayment {
  const LastPayment(this.date, this.amount, this.voucherNumber);

  factory LastPayment.fromJson(Json json) => LastPayment(json.date('date'), json.integer('amount'), json.str('voucherNumber'));

  final DateTime date;
  final int amount;
  final String voucherNumber;
}

class DealerHome {
  const DealerHome({
    required this.dealerNumber,
    required this.dealerName,
    required this.balance,
    required this.overdue,
    required this.incoming,
    required this.carsHeld,
    required this.onConsignment,
    required this.salesPending,
    required this.openInventoryRequests,
    required this.unreadNotifications,
    this.lastPayment,
    this.city,
    this.address,
    this.invoiceCount = 0,
    this.returnsWaiting = 0,
    this.passwordChangedAt,
  });

  factory DealerHome.fromJson(Json json) => DealerHome(
        dealerNumber: json.str('dealerNumber'),
        dealerName: json.str('dealerName'),
        balance: json.object('balance', Balance.fromJson),
        overdue: json.integer('overdue'),
        lastPayment: json.objectOrNull('lastPayment', LastPayment.fromJson),
        incoming: json.list('incoming', Shipment.fromJson),
        carsHeld: json.integer('carsHeld'),
        onConsignment: json.integer('onConsignment'),
        salesPending: json.integer('salesPending'),
        openInventoryRequests: json.integer('openInventoryRequests'),
        unreadNotifications: json.integer('unreadNotifications'),
        city: json.strOrNull('city'),
        address: json.strOrNull('address'),
        invoiceCount: json.integerOrNull('invoiceCount') ?? 0,
        returnsWaiting: json.integerOrNull('returnsWaiting') ?? 0,
        passwordChangedAt: json.utcOrNull('passwordChangedAtUtc'),
      );

  final String dealerNumber;
  final String dealerName;
  final Balance balance;
  final int overdue;
  final LastPayment? lastPayment;
  final List<Shipment> incoming;
  final int carsHeld;
  final int onConsignment;
  final int salesPending;
  final int openInventoryRequests;
  final int unreadNotifications;
  final String? city;
  final String? address;

  /// Sales invoices that are still open.
  final int invoiceCount;

  /// Return requests that wait for the company's answer.
  final int returnsWaiting;
  final DateTime? passwordChangedAt;
}

/// The models and the colours of the dealer's cars.
class CarOptions {
  const CarOptions(this.models, this.colors);

  factory CarOptions.fromJson(Json json) => CarOptions((json['models'] as List).cast<String>(), (json['colors'] as List).cast<String>());

  final List<String> models;
  final List<String> colors;
}

class SaleOffer {
  const SaleOffer(this.offerId, this.name, this.valueType, this.value);

  factory SaleOffer.fromJson(Json json) => SaleOffer(json.str('offerId'), json.str('name'),
      json.enumeration('valueType', OfferValueType.values, OfferValueType.none), json.decimalOrNull('value') ?? 0);

  final String offerId;
  final String name;
  final OfferValueType valueType;
  final double value;
}

class Offer {
  const Offer(this.id, this.name, this.kind, this.valueType, this.value, this.validTo, this.notes);

  factory Offer.fromJson(Json json) => Offer(
      json.str('id'),
      json.str('name'),
      json.enumeration('kind', OfferKind.values, OfferKind.service),
      json.enumeration('valueType', OfferValueType.values, OfferValueType.none),
      json.decimalOrNull('value') ?? 0,
      json.dateOrNull('validTo'),
      json.strOrNull('notes'));

  final String id;
  final String name;
  final OfferKind kind;
  final OfferValueType valueType;
  final double value;
  final DateTime? validTo;
  final String? notes;
}

class Sale {
  const Sale({
    required this.id,
    required this.number,
    required this.status,
    required this.isConsignment,
    required this.carId,
    required this.chassisNumber,
    required this.model,
    required this.type,
    required this.color,
    required this.invoiceNumber,
    required this.invoiceOutstanding,
    required this.invoiceUnsoldValue,
    required this.buyerName,
    required this.nationalId,
    required this.buyerPhone,
    required this.buyerAddress,
    required this.clientReportedNfc,
    required this.offers,
    required this.submittedAt,
    this.idFrontFileId,
    this.idBackFileId,
    this.salePrice,
    this.decidedAt,
    this.decisionNotes,
    this.warrantyStart,
    this.warrantyEnd,
    this.documentId,
    this.documentNumber,
    this.modelYear,
  });

  factory Sale.fromJson(Json json) => Sale(
        id: json.str('id'),
        number: json.str('number'),
        status: json.enumeration('status', SaleStatus.values, SaleStatus.pendingApproval),
        isConsignment: json.flag('isConsignment'),
        carId: json.str('carId'),
        chassisNumber: json.str('chassisNumber'),
        model: json.str('model'),
        modelYear: json.integerOrNull('modelYear'),
        type: json.str('type'),
        color: json.str('color'),
        invoiceNumber: json.str('invoiceNumber'),
        invoiceOutstanding: json.integer('invoiceOutstanding'),
        invoiceUnsoldValue: json.integer('invoiceUnsoldValue'),
        buyerName: json.str('buyerName'),
        nationalId: json.str('nationalId'),
        buyerPhone: json.str('buyerPhone'),
        buyerAddress: json.str('buyerAddress'),
        clientReportedNfc: json.flag('clientReportedNfc'),
        idFrontFileId: json.strOrNull('idFrontFileId'),
        idBackFileId: json.strOrNull('idBackFileId'),
        salePrice: json.integerOrNull('salePrice'),
        offers: json.list('offers', SaleOffer.fromJson),
        submittedAt: json.utc('submittedAtUtc'),
        decidedAt: json.utcOrNull('decidedAtUtc'),
        decisionNotes: json.strOrNull('decisionNotes'),
        warrantyStart: json.dateOrNull('warrantyStartDate'),
        warrantyEnd: json.dateOrNull('warrantyEndDate'),
        documentId: json.strOrNull('documentId'),
        documentNumber: json.strOrNull('documentNumber'),
      );

  final String id;
  final String number;
  final SaleStatus status;
  final bool isConsignment;
  final String carId;
  final String chassisNumber;
  final String model;
  final int? modelYear;
  final String type;
  final String color;
  final String invoiceNumber;
  final int invoiceOutstanding;
  final int invoiceUnsoldValue;
  final String buyerName;
  final String nationalId;
  final String buyerPhone;
  final String buyerAddress;
  final bool clientReportedNfc;
  final String? idFrontFileId;
  final String? idBackFileId;
  final int? salePrice;
  final List<SaleOffer> offers;
  final DateTime submittedAt;
  final DateTime? decidedAt;
  final String? decisionNotes;
  final DateTime? warrantyStart;
  final DateTime? warrantyEnd;
  final String? documentId;
  final String? documentNumber;

  /// Waiting for the sales department, or sent back to the dealer for a correction.
  bool get isOpen => status == SaleStatus.pendingApproval || status == SaleStatus.changesRequested;

  String get title => carTitle(model, modelYear);
}

class InventoryRequest {
  const InventoryRequest({
    required this.id,
    required this.number,
    required this.deadline,
    required this.isLate,
    required this.status,
    required this.requestedAt,
    required this.total,
    required this.pending,
    required this.submitted,
    required this.approved,
    required this.rejected,
    this.notes,
  });

  factory InventoryRequest.fromJson(Json json) {
    final progress = json['progress'] as Json;
    return InventoryRequest(
      id: json.str('id'),
      number: json.str('number'),
      deadline: json.date('deadline'),
      isLate: json.flag('isLate'),
      status: json.enumeration('status', InventoryRequestStatus.values, InventoryRequestStatus.open),
      notes: json.strOrNull('notes'),
      requestedAt: json.utc('requestedAtUtc'),
      total: progress.integer('total'),
      pending: progress.integer('pending'),
      submitted: progress.integer('submitted'),
      approved: progress.integer('approved'),
      rejected: progress.integer('rejected'),
    );
  }

  final String id;
  final String number;
  final DateTime deadline;
  final bool isLate;
  final InventoryRequestStatus status;
  final String? notes;
  final DateTime requestedAt;
  final int total;
  final int pending;
  final int submitted;
  final int approved;
  final int rejected;

  /// Cars whose video was sent. A rejected video has to be sent again.
  int get sent => submitted + approved;
}

class InventoryItem {
  const InventoryItem({
    required this.id,
    required this.carId,
    required this.chassisNumber,
    required this.model,
    required this.color,
    required this.status,
    this.submittedAt,
    this.reviewNotes,
    this.modelYear,
  });

  factory InventoryItem.fromJson(Json json) => InventoryItem(
        id: json.str('id'),
        carId: json.str('carId'),
        chassisNumber: json.str('chassisNumber'),
        model: json.str('model'),
        modelYear: json.integerOrNull('modelYear'),
        color: json.str('color'),
        status: json.enumeration('status', InventoryItemStatus.values, InventoryItemStatus.pending),
        submittedAt: json.utcOrNull('submittedAtUtc'),
        reviewNotes: json.strOrNull('reviewNotes'),
      );

  final String id;
  final String carId;
  final String chassisNumber;
  final String model;
  final int? modelYear;
  final String color;
  final InventoryItemStatus status;
  final DateTime? submittedAt;
  final String? reviewNotes;

  bool get needsVideo => status == InventoryItemStatus.pending || status == InventoryItemStatus.rejected;

  String get title => carTitle(model, modelYear);
}

class InventoryDetails {
  const InventoryDetails(this.request, this.items);

  factory InventoryDetails.fromJson(Json json) =>
      InventoryDetails(json.object('request', InventoryRequest.fromJson), json.list('items', InventoryItem.fromJson));

  final InventoryRequest request;
  final List<InventoryItem> items;
}

/// The random code that has to be seen in the video of one car.
class ChallengeCode {
  const ChallengeCode(this.code, this.expiresAt);

  factory ChallengeCode.fromJson(Json json) => ChallengeCode(json.str('code'), json.utc('expiresAtUtc'));

  final String code;
  final DateTime expiresAt;
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.isRead,
    this.entityType,
    this.entityId,
  });

  factory AppNotification.fromJson(Json json) => AppNotification(
        id: json.str('id'),
        type: json.str('type'),
        title: json.str('title'),
        body: json.str('body'),
        entityType: json.strOrNull('entityType'),
        entityId: json.strOrNull('entityId'),
        createdAt: json.utc('createdAtUtc'),
        isRead: json.flag('isRead'),
      );

  final String id;
  final String type;
  final String title;
  final String body;
  final String? entityType;
  final String? entityId;
  final DateTime createdAt;
  final bool isRead;
}
