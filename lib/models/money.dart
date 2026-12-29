import '../core/api/json.dart';
import 'car.dart';
import 'enums.dart';

/// Positive: the dealer owes the company. Negative: the dealer paid in advance.
class Balance {
  const Balance(this.amount, this.sign);

  factory Balance.fromJson(Json json) => Balance(json.integer('amount'), json.enumeration('sign', BalanceSign.values, BalanceSign.settled));

  final int amount;
  final BalanceSign sign;

  bool get isAdvance => sign == BalanceSign.advance;
}

class Invoice {
  const Invoice({
    required this.id,
    required this.number,
    required this.kind,
    required this.status,
    required this.issueDate,
    required this.isOverdue,
    required this.carCount,
    required this.soldCount,
    required this.total,
    required this.paid,
    required this.returned,
    required this.outstanding,
    required this.unsoldValue,
    this.terms,
    this.nextDueDate,
    this.originalInvoiceNumber,
  });

  factory Invoice.fromJson(Json json) => Invoice(
        id: json.str('id'),
        number: json.str('number'),
        kind: json.enumeration('kind', InvoiceKind.values, InvoiceKind.sales),
        terms: json.enumOrNull('terms', PaymentTerms.values),
        status: json.enumeration('status', InvoiceStatus.values, InvoiceStatus.open),
        issueDate: json.date('issueDate'),
        nextDueDate: json.dateOrNull('nextDueDate'),
        isOverdue: json.flag('isOverdue'),
        carCount: json.integer('carCount'),
        soldCount: json.integer('soldCount'),
        total: json.integer('total'),
        paid: json.integer('paid'),
        returned: json.integer('returned'),
        outstanding: json.integer('outstanding'),
        unsoldValue: json.integer('unsoldValue'),
        originalInvoiceNumber: json.strOrNull('originalInvoiceNumber'),
      );

  final String id;
  final String number;
  final InvoiceKind kind;
  final PaymentTerms? terms;
  final InvoiceStatus status;
  final DateTime issueDate;
  final DateTime? nextDueDate;
  final bool isOverdue;
  final int carCount;
  final int soldCount;
  final int total;
  final int paid;
  final int returned;

  /// Total − payments − returns. A sale to a buyer does not change it.
  final int outstanding;

  /// Value of the cars of this invoice the dealer still has. A sale or a return lowers it.
  final int unsoldValue;
  final String? originalInvoiceNumber;
}

class InvoiceLine {
  const InvoiceLine({
    required this.carId,
    required this.chassisNumber,
    required this.model,
    required this.type,
    required this.color,
    required this.amount,
    required this.state,
    required this.paid,
    required this.returned,
    required this.due,
    this.dueDate,
    this.buyerName,
    this.soldOn,
    this.modelYear,
  });

  factory InvoiceLine.fromJson(Json json) => InvoiceLine(
        carId: json.str('carId'),
        chassisNumber: json.str('chassisNumber'),
        model: json.str('model'),
        modelYear: json.integerOrNull('modelYear'),
        type: json.str('type'),
        color: json.str('color'),
        amount: json.integer('amount'),
        state: json.enumeration('state', InvoiceLineState.values, InvoiceLineState.withDealer),
        dueDate: json.dateOrNull('dueDate'),
        paid: json.integer('paid'),
        returned: json.integer('returned'),
        due: json.integer('due'),
        buyerName: json.strOrNull('buyerName'),
        soldOn: json.dateOrNull('soldOn'),
      );

  final String carId;
  final String chassisNumber;
  final String model;
  final int? modelYear;
  final String type;
  final String color;
  final int amount;
  final InvoiceLineState state;
  final DateTime? dueDate;
  final int paid;
  final int returned;
  final int due;
  final String? buyerName;
  final DateTime? soldOn;

  String get title => carTitle(model, modelYear);
}

class InvoiceDetails {
  const InvoiceDetails(this.invoice, this.lines);

  factory InvoiceDetails.fromJson(Json json) =>
      InvoiceDetails(json.object('invoice', Invoice.fromJson), json.list('lines', InvoiceLine.fromJson));

  final Invoice invoice;
  final List<InvoiceLine> lines;
}

class StatementEntry {
  const StatementEntry({
    required this.date,
    required this.kind,
    required this.reference,
    required this.description,
    required this.debit,
    required this.credit,
    required this.balance,
    this.model,
    this.modelYear,
  });

  factory StatementEntry.fromJson(Json json) => StatementEntry(
        date: json.date('date'),
        kind: json.enumeration('kind', LedgerEntryKind.values, LedgerEntryKind.carDebit),
        reference: json.str('reference'),
        description: json.str('description'),
        debit: json.integer('debit'),
        credit: json.integer('credit'),
        balance: json.object('balance', Balance.fromJson),
        model: json.strOrNull('model'),
        modelYear: json.integerOrNull('modelYear'),
      );

  final DateTime date;
  final LedgerEntryKind kind;
  final String reference;
  final String description;
  final int debit;
  final int credit;
  final Balance balance;

  /// The car of the movement.
  final String? model;
  final int? modelYear;

  String get title => switch ((kind, model)) {
        (LedgerEntryKind.carDebit, final model?) => carTitle(model, modelYear),
        (LedgerEntryKind.returnCredit, final model?) => 'إرجاع $model',
        _ => description,
      };
}

class ConsignmentCar {
  const ConsignmentCar(this.carId, this.chassisNumber, this.model, this.invoiceNumber, this.receivedAt, this.days, this.amount, this.modelYear);

  factory ConsignmentCar.fromJson(Json json) => ConsignmentCar(json.str('carId'), json.str('chassisNumber'), json.str('model'),
      json.str('invoiceNumber'), json.utc('receivedAtUtc'), json.integer('days'), json.integer('amount'), json.integerOrNull('modelYear'));

  final String carId;
  final String chassisNumber;
  final String model;
  final String invoiceNumber;
  final DateTime receivedAt;
  final int days;
  final int amount;
  final int? modelYear;

  String get title => carTitle(model, modelYear);
}

class Statement {
  const Statement({
    required this.entries,
    required this.current,
    required this.overdue,
    required this.consignmentValue,
    required this.consignments,
  });

  factory Statement.fromJson(Json json) => Statement(
        entries: json.list('entries', StatementEntry.fromJson),
        current: json.object('current', Balance.fromJson),
        overdue: json.integer('overdue'),
        consignmentValue: json.integer('consignmentValue'),
        consignments: json.list('consignments', ConsignmentCar.fromJson),
      );

  /// Oldest first, as the server sends them.
  final List<StatementEntry> entries;
  final Balance current;
  final int overdue;
  final int consignmentValue;
  final List<ConsignmentCar> consignments;

  int get totalDebit => entries.fold(0, (sum, entry) => sum + entry.debit);
  int get totalCredit => entries.fold(0, (sum, entry) => sum + entry.credit);
}
