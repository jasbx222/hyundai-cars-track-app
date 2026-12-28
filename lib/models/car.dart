import '../core/api/json.dart';
import 'enums.dart';

/// How people name a car: "توسان 2026".
String carTitle(String model, int? year) => year == null ? model : '$model $year';

class Car {
  const Car({
    required this.id,
    required this.chassisNumber,
    required this.model,
    required this.type,
    required this.color,
    required this.status,
    required this.warehouseName,
    required this.onConsignment,
    required this.location,
    required this.statusSince,
    this.engineSize,
    this.modelYear,
    this.orderNumber,
    this.dealerName,
    this.wholesalePrice,
  });

  factory Car.fromJson(Json json) => Car(
        id: json.str('id'),
        chassisNumber: json.str('chassisNumber'),
        model: json.str('model'),
        type: json.str('type'),
        color: json.str('color'),
        engineSize: json.strOrNull('engineSize'),
        modelYear: json.integerOrNull('modelYear'),
        orderNumber: json.strOrNull('orderNumber'),
        status: json.enumeration('status', CarStatus.values, CarStatus.atDealer),
        warehouseName: json.str('warehouseName'),
        onConsignment: json.flag('onConsignment'),
        location: json.str('location'),
        statusSince: json.utc('statusSinceUtc'),
        dealerName: json.strOrNull('dealerName'),
        wholesalePrice: json.list('prices', (price) => (price.str('code'), price.integer('amount'))).where((price) => price.$1 == 'wholesale').firstOrNull?.$2,
      );

  final String id;
  final String chassisNumber;
  final String model;
  final String type;
  final String color;
  final String? engineSize;
  final int? modelYear;
  final String? orderNumber;
  final CarStatus status;
  final String warehouseName;
  final bool onConsignment;
  final String location;
  final DateTime statusSince;
  final String? dealerName;

  /// What the company charges a dealer. Sent only to accounts that may see it.
  final int? wholesalePrice;

  String get title => carTitle(model, modelYear);
}

/// A car on the dealer's list, with what its card shows.
class DealerCar {
  const DealerCar({
    required this.id,
    required this.chassisNumber,
    required this.model,
    required this.type,
    required this.color,
    required this.status,
    required this.onConsignment,
    this.engineSize,
    this.modelYear,
    this.days,
    this.invoiceNumber,
    this.terms,
    this.invoiceAmount,
    this.dueDate,
    this.saleId,
    this.saleStatus,
    this.salePrice,
    this.saleSubmittedAt,
    this.soldAt,
  });

  factory DealerCar.fromJson(Json json) => DealerCar(
        id: json.str('id'),
        chassisNumber: json.str('chassisNumber'),
        model: json.str('model'),
        type: json.str('type'),
        color: json.str('color'),
        engineSize: json.strOrNull('engineSize'),
        modelYear: json.integerOrNull('modelYear'),
        status: json.enumeration('status', CarStatus.values, CarStatus.atDealer),
        onConsignment: json.flag('onConsignment'),
        days: json.integerOrNull('days'),
        invoiceNumber: json.strOrNull('invoiceNumber'),
        terms: json.enumOrNull('terms', PaymentTerms.values),
        invoiceAmount: json.integerOrNull('invoiceAmount'),
        dueDate: json.dateOrNull('dueDate'),
        saleId: json.strOrNull('saleId'),
        saleStatus: json.enumOrNull('saleStatus', SaleStatus.values),
        salePrice: json.integerOrNull('salePrice'),
        saleSubmittedAt: json.utcOrNull('saleSubmittedAtUtc'),
        soldAt: json.utcOrNull('soldAtUtc'),
      );

  final String id;
  final String chassisNumber;
  final String model;
  final String type;
  final String color;
  final String? engineSize;
  final int? modelYear;
  final CarStatus status;
  final bool onConsignment;

  /// Full days at the dealer. Empty until the car arrives.
  final int? days;
  final String? invoiceNumber;
  final PaymentTerms? terms;

  /// What the company charges the dealer.
  final int? invoiceAmount;
  final DateTime? dueDate;
  final String? saleId;
  final SaleStatus? saleStatus;

  /// What the buyer pays the dealer.
  final int? salePrice;
  final DateTime? saleSubmittedAt;
  final DateTime? soldAt;

  String get title => carTitle(model, modelYear);
}

class DealerCarCounts {
  const DealerCarCounts({required this.held, required this.invoice, required this.consignment, required this.inTransit, required this.sold});

  factory DealerCarCounts.fromJson(Json json) => DealerCarCounts(
        held: json.integer('held'),
        invoice: json.integer('invoice'),
        consignment: json.integer('consignment'),
        inTransit: json.integer('inTransit'),
        sold: json.integer('sold'),
      );

  final int held;
  final int invoice;
  final int consignment;
  final int inTransit;
  final int sold;
}

class CarInvoice {
  const CarInvoice(this.invoiceId, this.number, this.kind, this.issueDate, this.amount, this.state, this.due, this.terms, this.dueDate);

  factory CarInvoice.fromJson(Json json) => CarInvoice(
      json.str('invoiceId'),
      json.str('number'),
      json.enumeration('kind', InvoiceKind.values, InvoiceKind.sales),
      json.date('issueDate'),
      json.integer('amount'),
      json.enumeration('state', InvoiceLineState.values, InvoiceLineState.withDealer),
      json.integer('due'),
      json.enumOrNull('terms', PaymentTerms.values),
      json.dateOrNull('dueDate'));

  final String invoiceId;
  final String number;
  final InvoiceKind kind;
  final DateTime issueDate;
  final int amount;
  final InvoiceLineState state;
  final int due;
  final PaymentTerms? terms;
  final DateTime? dueDate;
}

class Movement {
  const Movement({required this.typeName, required this.from, required this.to, required this.occurredAt, required this.actorName, this.driverName, this.notes});

  factory Movement.fromJson(Json json) => Movement(
        typeName: json.str('typeName'),
        from: json.str('from'),
        to: json.str('to'),
        occurredAt: json.utc('occurredAtUtc'),
        actorName: json.str('actorName'),
        driverName: json.strOrNull('driverName'),
        notes: json.strOrNull('notes'),
      );

  final String typeName;
  final String from;
  final String to;
  final DateTime occurredAt;
  final String actorName;
  final String? driverName;
  final String? notes;

  /// A sale request, for example, happens in one place, and a car that enters the system comes from nowhere ("—").
  String get route => from == to || from == '—' ? to : '$from ← $to';
}

class CarPhoto {
  const CarPhoto(this.fileId, this.kind, this.takenAt);

  factory CarPhoto.fromJson(Json json) =>
      CarPhoto(json.str('fileId'), json.enumeration('kind', PhotoKind.values, PhotoKind.other), json.utc('takenAtUtc'));

  final String fileId;
  final PhotoKind kind;
  final DateTime takenAt;
}

class CarDocument {
  const CarDocument(this.id, this.number, this.kind, this.issuedAt);

  factory CarDocument.fromJson(Json json) => CarDocument(json.str('id'), json.str('number'),
      json.enumeration('kind', TransferDocumentKind.values, TransferDocumentKind.transport), json.utc('issuedAtUtc'));

  final String id;
  final String number;
  final TransferDocumentKind kind;
  final DateTime issuedAt;
}

class Custody {
  const Custody(this.startedAt, this.endedAt, this.days, this.onConsignment);

  factory Custody.fromJson(Json json) =>
      Custody(json.utc('startedAtUtc'), json.utcOrNull('endedAtUtc'), json.integer('days'), json.flag('onConsignment'));

  final DateTime startedAt;
  final DateTime? endedAt;
  final int days;
  final bool onConsignment;
}

class CarBuyer {
  const CarBuyer({
    required this.saleId,
    required this.fullName,
    required this.nationalId,
    required this.phone,
    required this.address,
    required this.clientReportedNfc,
    this.salePrice,
    this.soldAt,
    this.warrantyStart,
    this.warrantyEnd,
  });

  factory CarBuyer.fromJson(Json json) => CarBuyer(
        saleId: json.str('saleId'),
        fullName: json.str('fullName'),
        nationalId: json.str('nationalId'),
        phone: json.str('phone'),
        address: json.str('address'),
        salePrice: json.integerOrNull('salePrice'),
        soldAt: json.utcOrNull('soldAtUtc'),
        warrantyStart: json.dateOrNull('warrantyStartDate'),
        warrantyEnd: json.dateOrNull('warrantyEndDate'),
        clientReportedNfc: json.flag('clientReportedNfc'),
      );

  final String saleId;
  final String fullName;
  final String nationalId;
  final String phone;
  final String address;
  final int? salePrice;
  final DateTime? soldAt;
  final DateTime? warrantyStart;
  final DateTime? warrantyEnd;

  /// The phone said it read the card by NFC. The server did not verify it.
  final bool clientReportedNfc;
}

class CarDetails {
  const CarDetails({
    required this.car,
    required this.movements,
    required this.photos,
    required this.invoices,
    required this.documents,
    required this.custodies,
    this.buyer,
  });

  factory CarDetails.fromJson(Json json) => CarDetails(
        car: json.object('car', Car.fromJson),
        movements: (json['log'] as Json).list('movements', Movement.fromJson),
        photos: json.list('photos', CarPhoto.fromJson),
        invoices: json.list('invoices', CarInvoice.fromJson),
        documents: json.list('documents', CarDocument.fromJson),
        custodies: json.list('custodies', Custody.fromJson),
        buyer: json.objectOrNull('buyer', CarBuyer.fromJson),
      );

  final Car car;
  final List<Movement> movements;
  final List<CarPhoto> photos;
  final List<CarInvoice> invoices;
  final List<CarDocument> documents;
  final List<Custody> custodies;
  final CarBuyer? buyer;

  /// The invoice the dealer holds this car on, or the newest one.
  CarInvoice? get currentInvoice {
    for (final invoice in invoices) {
      if (invoice.state == InvoiceLineState.withDealer) return invoice;
    }
    return invoices.firstOrNull;
  }

  /// Issued when the company approves a sale.
  CarDocument? get ownershipDocument => documents.where((document) => document.kind == TransferDocumentKind.ownership).lastOrNull;

  Custody? get currentCustody => custodies.where((custody) => custody.endedAt == null).firstOrNull;
}
